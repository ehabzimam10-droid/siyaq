import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/task_item.dart';
import '../../../core/services/hijri_calendar_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../goals/providers/side_goals_provider.dart';
import '../../goals/screens/side_goals_screen.dart';
import '../../settings/providers/settings_provider.dart';
import '../../tours/tour_models.dart';
import '../providers/schedule_provider.dart';
import '../widgets/task_addition_sheet.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final ScrollController scrollController;

  const DashboardScreen({
    super.key,
    required this.scrollController,
  });

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _selectedFilter = 'all'; // 'all', 'remaining', 'completed', 'prayers', 'sleep'
  final GlobalKey _currentTaskKey = GlobalKey();
  DateTime? _lastScrolledDate;

  // إيجاد مؤشر المهمة أو الصلاة الأقرب للوقت الحالي
  int _findClosestTaskIndex(List<TaskItem> tasks) {
    if (tasks.isEmpty) return -1;
    final now = DateTime.now();

    // 1. مهمة جارية الآن
    int idx = tasks.indexWhere((t) =>
        (t.startTime.isBefore(now) || t.startTime.isAtSameMomentAs(now)) &&
        (t.endTime.isAfter(now) || t.endTime.isAtSameMomentAs(now)));
    if (idx != -1) return idx;

    // 2. أول مهمة قادمة بعد الآن
    idx = tasks.indexWhere((t) => t.startTime.isAfter(now));
    if (idx != -1) return idx;

    // 3. آخر مهمة إذا انتهت جميع المهام
    return tasks.length - 1;
  }

  // التمرير التلقائي السلس لأقرب مهمة للوقت الحالي عند فتح الصفحة
  void _checkAndScrollToCurrentTask(List<TaskItem> tasks, DateTime selectedDate, int targetIndex) {
    final now = DateTime.now();
    final isToday = selectedDate.year == now.year && selectedDate.month == now.month && selectedDate.day == now.day;
    if (!isToday || tasks.isEmpty || targetIndex == -1) return;

    if (_lastScrolledDate != null &&
        _lastScrolledDate!.year == selectedDate.year &&
        _lastScrolledDate!.month == selectedDate.month &&
        _lastScrolledDate!.day == selectedDate.day) {
      return;
    }

    _lastScrolledDate = selectedDate;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        if (_currentTaskKey.currentContext != null) {
          Scrollable.ensureVisible(
            _currentTaskKey.currentContext!,
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeInOutCubic,
            alignment: 0.12,
          );
        } else if (widget.scrollController.hasClients) {
          final approxOffset = (280.0 + (targetIndex * 85.0))
              .clamp(0.0, widget.scrollController.position.maxScrollExtent);
          widget.scrollController.animateTo(
            approxOffset,
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeInOutCubic,
          );
        }
      });
    });
  }

  // فتح ورقة إضافة المهمة مع أوقات فراغ محددة مسبقاً
  void _openAddTaskAtSlot(BuildContext context, DateTime date, TimeOfDay start, TimeOfDay end) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TaskAdditionSheet(
        initialDate: date,
        initialStartTime: start,
        initialEndTime: end,
        allowedTaskType: 'single_date',
      ),
    );
  }

  // تعيين حالة المهمة ليوم محدد فقط ('completed' | 'skipped' | 'pending') دون تعديل الروتين الثابت
  Future<void> _setTaskStatus(
    BuildContext context,
    TaskItem task,
    DateTime date,
    String status,
  ) async {
    await ref
        .read(scheduleProvider.notifier)
        .setTaskStatusForDate(task, date, status);
    if (!context.mounted) return;
    final isAr = context.isArabic;
    if (status == 'completed') {
      SiyaqToast.show(
        context,
        context.l10n.taskDoneToast,
        type: SiyaqToastType.success,
      );
    } else if (status == 'skipped') {
      SiyaqToast.show(
        context,
        isAr ? 'تم تحديد المهمة كغير منجزة لهذا اليوم' : 'Marked as not completed for today',
        type: SiyaqToastType.info,
      );
    } else {
      SiyaqToast.show(
        context,
        context.l10n.taskUndoneToast,
        type: SiyaqToastType.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final isAr = context.isArabic;
    final localeTag = isAr ? 'ar' : 'en';
    final selectedDate = ref.watch(selectedDateProvider);
    final settings = ref.watch(settingsProvider);
    ref.watch(scheduleProvider);
    final prayerTimesAsync = ref.watch(prayerTimesProvider(selectedDate));
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Container(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: prayerTimesAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: SiyaqColors.accentGold),
          ),
          error: (err, stack) => Center(
            child: Text(l10n.prayerLoadError('$err')),
          ),
          data: (prayers) {
            // جلب المهام وتكييفها ديناميكياً
            final notifier = ref.read(scheduleProvider.notifier);
            final allAdjustedTasks =
                notifier.getAdjustedTasksForDate(selectedDate, prayers);
            final activeSpecialDay =
                notifier.resolveSpecialDayForDate(selectedDate);

            // تصفية المهام وفق الفلتر النشط
            final adjustedTasks = allAdjustedTasks.where((task) {
              final status = notifier.getTaskStatusForDate(task, selectedDate);
              if (_selectedFilter == 'remaining') {
                return task.taskType != 'free_time' &&
                    task.taskType != 'prayer_block' &&
                    !task.isSleepTime &&
                    status == 'pending';
              } else if (_selectedFilter == 'completed') {
                return task.taskType != 'free_time' &&
                    task.taskType != 'prayer_block' &&
                    status == 'completed';
              } else if (_selectedFilter == 'prayers') {
                return task.taskType == 'prayer_block';
              } else if (_selectedFilter == 'sleep') {
                return task.isSleepTime;
              }
              return true; // 'all'
            }).toList();

            // حساب إحصائيات الإنجاز اليومي للمهام الفعلية (تُحسب المنجزة فقط عند تأكيد المستخدم)
            final now = DateTime.now();
            final actualTasks = allAdjustedTasks
                .where((t) =>
                    t.taskType != 'free_time' &&
                    t.taskType != 'prayer_block' &&
                    !t.isSleepTime)
                .toList();
            final completedCount = actualTasks
                .where((t) => notifier.getTaskStatusForDate(t, selectedDate) == 'completed')
                .length;
            final pendingCount = actualTasks
                .where((t) => notifier.getTaskStatusForDate(t, selectedDate) == 'pending')
                .length;
            final overdueCount = actualTasks
                .where((t) =>
                    notifier.getTaskStatusForDate(t, selectedDate) == 'pending' &&
                    t.endTime.isBefore(now))
                .length;
            final totalCount = actualTasks.length;
            final progressRatio = totalCount > 0 ? (completedCount / totalCount) : 0.0;

            // إيجاد المهمة الأقرب للوقت الحالي والتمرير إليها تلقائياً
            final closestIndex = _findClosestTaskIndex(adjustedTasks);
            _checkAndScrollToCurrentTask(adjustedTasks, selectedDate, closestIndex);

            // جلب الصلاة القادمة والوقت المتبقي لها
            final nextPrayer = prayers.getNextPrayer(DateTime.now());
            final difference = nextPrayer['difference'] as Duration;
            final hours = difference.inHours;
            final minutes = difference.inMinutes % 60;
            final countdownStr = hours > 0
                ? l10n.remainingHoursMinutes(hours, minutes)
                : l10n.remainingMinutes(minutes);

            return Align(
              alignment: Alignment.topCenter,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1080.0),
                child: RefreshIndicator(
                  color: SiyaqColors.accentGold,
                  backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  edgeOffset: 85.0,
                  onRefresh: () async {
                    ref.invalidate(scheduleProvider);
                    ref.invalidate(prayerTimesProvider(selectedDate));
                    await Future.delayed(const Duration(milliseconds: 450));
                    if (context.mounted) {
                      SiyaqToast.show(
                        context,
                        l10n.dashboardRefreshed,
                        type: SiyaqToastType.info,
                      );
                    }
                  },
                  child: ListView(
                    controller: widget.scrollController,
                    physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                    padding: EdgeInsets.only(
                      top: 90.0,
                      left: isMobile ? 12.0 : 20.0,
                      right: isMobile ? 12.0 : 20.0,
                      bottom: 100.0,
                    ),
                    children: [
                      // 1. كارت الصلاة القادمة المتجاوب
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: TourTarget(
                          id: TourTargetId.prayerBanner,
                          child: SolariumGlassContainer(
                            margin: EdgeInsets.zero,
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 14.0 : 18.0,
                              vertical: isMobile ? 12.0 : 16.0,
                            ),
                          boxShadow: [
                            BoxShadow(
                              color: SiyaqColors.accentGold.withOpacity(isDark ? 0.15 : 0.08),
                              blurRadius: 30,
                              spreadRadius: -5,
                              offset: const Offset(0, 10),
                            ),
                          ],
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(isMobile ? 8 : 10),
                                decoration: BoxDecoration(
                                  color: (isDark ? SiyaqColors.accentGold : const Color(0xFFB45309)).withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.mosque_rounded,
                                  color: isDark ? SiyaqColors.accentGold : const Color(0xFFB45309),
                                  size: isMobile ? 20 : 22,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.nextPrayerTitle(
                                        context.localizePrayerTitle(nextPrayer['name'] as String),
                                      ),
                                      style: TextStyle(
                                        fontSize: isMobile ? 14 : 16,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? SiyaqColors.accentGold : const Color(0xFFB45309),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      countdownStr,
                                      style: TextStyle(
                                        fontSize: isMobile ? 11 : 13,
                                        color: isDark ? SiyaqColors.darkTextSecondary : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                DateFormat('hh:mm a', localeTag).format(nextPrayer['time']),
                                style: TextStyle(
                                  fontSize: isMobile ? 16 : 19,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? SiyaqColors.accentGold : const Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 2. كارت مؤشر الإنجاز والإنتاجية لليوم
                    if (totalCount > 0)
                      SolariumGlassContainer(
                        margin: const EdgeInsets.only(bottom: 12.0),
                        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.trending_up_rounded,
                                      size: 16,
                                      color: isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      l10n.todayProgress,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (overdueCount > 0) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.2 : 0.16),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          isAr ? '$overdueCount بانتظار التأكيد' : '$overdueCount overdue',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488)).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        l10n.progressRatio(completedCount, totalCount, (progressRatio * 100).toInt()),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: progressRatio,
                                minHeight: 6,
                                backgroundColor: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  progressRatio == 1.0
                                      ? (isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488))
                                      : (isDark ? SiyaqColors.accentGold : const Color(0xFFD97706)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // 3. شريط الفلاتر السريعة
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: TourTarget(
                        id: TourTargetId.dashboardFilters,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.zero,
                          child: Row(
                            children: [
                              _buildFilterChip('all', l10n.filterAll(allAdjustedTasks.length), isDark),
                              const SizedBox(width: 6),
                              _buildFilterChip('remaining', l10n.filterRemaining(pendingCount), isDark),
                              const SizedBox(width: 6),
                              _buildFilterChip('completed', l10n.filterCompleted(completedCount), isDark),
                              const SizedBox(width: 6),
                              _buildFilterChip('prayers', l10n.filterPrayers, isDark),
                              const SizedBox(width: 6),
                              _buildFilterChip('sleep', l10n.filterSleep, isDark),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // شريط الوصول السريع: الأهداف والمهام المرنة + سجل الإنجازات
                    Builder(
                      builder: (ctx) {
                        final goals = ref.watch(sideGoalsProvider);
                        final activeGoalsCount =
                            goals.where((g) => !g.isCompleted).length;
                        final completedGoalsCount =
                            goals.where((g) => g.isCompleted).length;
                        final scheduleCompletionsCount = ref
                            .watch(scheduleProvider)
                            .taskCompletions
                            .values
                            .fold<int>(
                              0,
                              (acc, m) =>
                                  acc +
                                  m.values.where((v) => v == 'completed').length,
                            );
                        final totalAchieved =
                            completedGoalsCount + scheduleCompletionsCount;
                        final gold = isDark
                            ? SiyaqColors.accentGold
                            : const Color(0xFFD97706);
                        final teal = isDark
                            ? SiyaqColors.accentTeal
                            : const Color(0xFF0D9488);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10.0),
                          child: Row(
                            children: [
                              Expanded(
                                child: SolariumGlassContainer(
                                  borderRadius: 18,
                                  padding: EdgeInsets.zero,
                                  child: Material(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(18),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(18),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const SideGoalsScreen(
                                              initialTab: 0,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(Icons.flag_rounded,
                                                color: gold, size: 18),
                                            const SizedBox(width: 7),
                                            Expanded(
                                              child: Text(
                                                isAr
                                                    ? 'الأهداف المرنة'
                                                    : 'Flexible Goals',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDark
                                                      ? Colors.white
                                                      : const Color(0xFF0F172A),
                                                ),
                                              ),
                                            ),
                                            if (activeGoalsCount > 0)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: gold.withValues(
                                                      alpha: 0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  '$activeGoalsCount',
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: gold,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SolariumGlassContainer(
                                  borderRadius: 18,
                                  padding: EdgeInsets.zero,
                                  child: Material(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(18),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(18),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const SideGoalsScreen(
                                              initialTab: 1,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(Icons.emoji_events_rounded,
                                                color: teal, size: 18),
                                            const SizedBox(width: 7),
                                            Expanded(
                                              child: Text(
                                                isAr
                                                    ? 'سجل الإنجازات'
                                                    : 'Achievements',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDark
                                                      ? Colors.white
                                                      : const Color(0xFF0F172A),
                                                ),
                                              ),
                                            ),
                                            if (totalAchieved > 0)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: teal.withValues(
                                                      alpha: 0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  '$totalAchieved',
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: teal,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    // عنوان قسم الجدول والتاريخ
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  l10n.dashboardScheduleTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isMobile ? 16 : 18,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              if (activeSpecialDay != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: (isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488))
                                        .withValues(alpha: isDark ? 0.2 : 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 12,
                                        color: isDark ? SiyaqColors.accentTeal : const Color(0xFF0F766E),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        activeSpecialDay.name,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? SiyaqColors.accentTeal : const Color(0xFF0F766E),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            HijriCalendarService.formatDate(
                              selectedDate,
                              calendarType: settings.calendarType,
                              isArabic: isAr,
                              hijriOffsetDays: settings.hijriOffsetDays,
                              hijriAutoAdjust: settings.hijriAutoAdjust,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isMobile ? 12 : 13,
                              color: isDark ? SiyaqColors.darkTextSecondary : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (adjustedTasks.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40.0),
                          child: Column(
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 50,
                                color: isDark ? SiyaqColors.darkTextSecondary : const Color(0xFF94A3B8),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                l10n.dashboardEmptyFilter,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isDark ? Colors.grey : const Color(0xFF64748B),
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...adjustedTasks.asMap().entries.map((entry) {
                        final index = entry.key;
                        final task = entry.value;
                        final startStr = DateFormat('hh:mm a').format(task.startTime);
                        final endStr = DateFormat('hh:mm a').format(task.endTime);

                        Widget slotWidget;
                        // 1. تصميم وقت الفراغ
                        if (task.taskType == 'free_time') {
                          slotWidget = _buildFreeTimeSlot(context, task, startStr, endStr, isDark, isMobile, selectedDate);
                        } else if (task.taskType == 'prayer_block') {
                          // 2. تصميم الصلاة
                          slotWidget = _buildPrayerTimeSlot(context, task, startStr, endStr, isDark, isMobile);
                        } else if (task.isSleepTime) {
                          // 3. تصميم وقت النوم
                          slotWidget = _buildSleepTimeSlot(context, task, startStr, endStr, isDark, isMobile);
                        } else {
                          // 4. تصميم المهمة العادية
                          final taskStatus =
                              notifier.getTaskStatusForDate(task, selectedDate);
                          slotWidget = _buildRegularTaskSlot(
                            context,
                            task,
                            selectedDate,
                            taskStatus,
                            startStr,
                            endStr,
                            isDark,
                            isMobile,
                          );
                        }

                        if (index == closestIndex) {
                          return KeyedSubtree(
                            key: _currentTaskKey,
                            child: slotWidget,
                          );
                        }
                        return slotWidget;
                      }).toList(),
                  ],
                ),
              ),
            ),
          );
          },
        ),
      ),
    );
  }

  Widget _buildFilterChip(String filterId, String label, bool isDark) {
    final isSelected = _selectedFilter == filterId;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter = filterId;
        });
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? SiyaqColors.accentGold : const Color(0xFFB45309))
              : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : (isDark ? Colors.white10 : const Color(0xFFCBD5E1)),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.white70 : const Color(0xFF334155)),
          ),
        ),
      ),
    );
  }

  // ودجت وقت الفراغ
  Widget _buildFreeTimeSlot(BuildContext context, TaskItem task, String start, String end, bool isDark, bool isMobile, DateTime date) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildTimeColumn(start, end, isDark, isMobile),
          _buildTimelineIndicator(isDark ? Colors.grey.withOpacity(0.5) : const Color(0xFF94A3B8), isDashed: true),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => _openAddTaskAtSlot(
                context,
                date,
                TimeOfDay.fromDateTime(task.startTime),
                TimeOfDay.fromDateTime(task.endTime),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                    style: BorderStyle.solid,
                    width: 1.2,
                  ),
                  color: isDark ? Colors.transparent : const Color(0x73FFFFFF),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.add_circle_outline_rounded, 
                      size: 16, 
                      color: isDark ? Colors.white38 : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      context.l10n.freeTimeTapToAdd,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white38 : const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ودجت أوقات الصلوات المجدولة (تمييز بصري فائق بين الصلوات الحالية والمنتهية)
  Widget _buildPrayerTimeSlot(BuildContext context, TaskItem task, String start, String end, bool isDark, bool isMobile) {
    final l10n = context.l10n;
    final isPast = task.endTime.isBefore(DateTime.now());
    final emeraldColor = isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
    final mutedColor = isDark ? Colors.white38 : const Color(0xFF94A3B8);

    return Opacity(
      opacity: isPast ? 0.45 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildTimeColumn(start, end, isDark, isMobile, isPast: isPast),
            _buildTimelineIndicator(isPast ? mutedColor : emeraldColor),
            const SizedBox(width: 8),
            Expanded(
              child: SolariumGlassContainer(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                customBgColor: isPast 
                    ? (isDark ? const Color(0x08FFFFFF) : const Color(0x60E2E8F0))
                    : (isDark ? const Color(0x142DD4BF) : const Color(0x66CCFBF1)),
                customBorderColor: isPast
                    ? (isDark ? Colors.white12 : const Color(0xFFCBD5E1))
                    : (isDark ? const Color(0x502DD4BF) : const Color(0xFF0D9488)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: isPast
                                ? (isDark ? Colors.white10 : const Color(0xFFE2E8F0))
                                : (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488)).withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.mosque_rounded, color: isPast ? mutedColor : emeraldColor, size: 16),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.localizePrayerTitle(task.title),
                            style: TextStyle(
                              fontSize: isMobile ? 14 : 15,
                              fontWeight: FontWeight.bold,
                              color: isPast ? mutedColor : emeraldColor,
                              decoration: isPast ? TextDecoration.lineThrough : null,
                              decorationColor: mutedColor,
                              decorationThickness: 2.0,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isPast
                                ? (isDark ? Colors.white10 : const Color(0xFFF1F5F9))
                                : (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488)).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isPast ? l10n.prayerEndedBadge : l10n.prayerObligatoryBadge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isPast ? mutedColor : emeraldColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isPast ? l10n.prayerEndedDesc : l10n.prayerActiveDesc,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: isPast ? mutedColor : (isDark ? Colors.white60 : const Color(0xFF64748B)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ودجت وقت النوم
  Widget _buildSleepTimeSlot(BuildContext context, TaskItem task, String start, String end, bool isDark, bool isMobile) {
    final isPast = task.endTime.isBefore(DateTime.now());
    final indigoColor = isDark ? Colors.indigoAccent : const Color(0xFF4338CA);
    final mutedColor = isDark ? Colors.white38 : const Color(0xFF94A3B8);

    return Opacity(
      opacity: isPast ? 0.45 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildTimeColumn(start, end, isDark, isMobile, isPast: isPast),
            _buildTimelineIndicator(isPast ? mutedColor : indigoColor),
            const SizedBox(width: 8),
            Expanded(
              child: SolariumGlassContainer(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                customBgColor: isPast
                    ? (isDark ? const Color(0x08FFFFFF) : const Color(0x60E2E8F0))
                    : (isDark ? Colors.indigoAccent.withOpacity(0.08) : const Color(0x66EEF2FF)),
                customBorderColor: isPast
                    ? (isDark ? Colors.white12 : const Color(0xFFCBD5E1))
                    : (isDark ? Colors.indigoAccent.withOpacity(0.2) : const Color(0x99C7D2FE)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: isPast
                                ? (isDark ? Colors.white10 : const Color(0xFFE2E8F0))
                                : (isDark ? Colors.indigoAccent.withOpacity(0.15) : const Color(0xFFE0E7FF)),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.bedtime_rounded, color: isPast ? mutedColor : indigoColor, size: 16),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            task.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isPast ? mutedColor : indigoColor,
                              decoration: isPast ? TextDecoration.lineThrough : null,
                              decorationColor: mutedColor,
                              decorationThickness: 2.0,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (task.isContinuation)
                          _buildBadge(context.l10n.badgeContinuation, isDark ? Colors.tealAccent : const Color(0xFF0F766E), isDark ? Colors.tealAccent.withOpacity(0.15) : const Color(0xFFCCFBF1)),
                        if (isPast)
                          _buildBadge(context.l10n.badgePast, mutedColor, isDark ? Colors.white10 : const Color(0xFFF1F5F9)),
                        Text(
                          context.l10n.sleepQuietDesc,
                          style: TextStyle(
                            fontSize: 10.5, 
                            color: isPast ? mutedColor : (isDark ? Colors.grey : const Color(0xFF64748B)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ودجت المهمة العادية (3 حالات واضحة لكل يوم: منجزة / بانتظار التأكيد بعد انتهاء وقتها / غير منجزة)
  Widget _buildRegularTaskSlot(
    BuildContext context,
    TaskItem task,
    DateTime selectedDate,
    String taskStatus,
    String start,
    String end,
    bool isDark,
    bool isMobile,
  ) {
    final isAr = context.isArabic;
    final isPast = task.endTime.isBefore(DateTime.now());
    final isCompleted = taskStatus == 'completed';
    final isSkipped = taskStatus == 'skipped';
    final isOverduePending = taskStatus == 'pending' && isPast;

    final mutedColor = isDark ? Colors.white38 : const Color(0xFF94A3B8);
    final tealColor = isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);
    final amberColor = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

    final statusColor = isCompleted
        ? tealColor
        : isSkipped
            ? mutedColor
            : isOverduePending
                ? amberColor
                : (task.isFlexible
                    ? (isDark ? SiyaqColors.accentGold : const Color(0xFFD97706))
                    : Colors.redAccent);

    return Opacity(
      opacity: isCompleted ? 0.62 : (isSkipped ? 0.52 : 1.0),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildTimeColumn(start, end, isDark, isMobile, isPast: isCompleted || isSkipped),
            _buildTimelineIndicator(statusColor),
            const SizedBox(width: 8),
            Expanded(
              child: SolariumGlassContainer(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                customBgColor: isCompleted
                    ? (isDark ? const Color(0x102DD4BF) : const Color(0x55CCFBF1))
                    : isSkipped
                        ? (isDark ? const Color(0x08FFFFFF) : const Color(0x60E2E8F0))
                        : isOverduePending
                            ? (isDark ? const Color(0x14F59E0B) : const Color(0x70FEF3C7))
                            : null,
                customBorderColor: isCompleted
                    ? tealColor.withValues(alpha: 0.45)
                    : isSkipped
                        ? (isDark ? Colors.white12 : const Color(0xFFCBD5E1))
                        : isOverduePending
                            ? amberColor.withValues(alpha: 0.6)
                            : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: Icon(
                            isCompleted
                                ? Icons.check_circle_rounded
                                : isSkipped
                                    ? Icons.cancel_rounded
                                    : Icons.radio_button_unchecked_rounded,
                            color: isCompleted
                                ? tealColor
                                : isSkipped
                                    ? mutedColor
                                    : isOverduePending
                                        ? amberColor
                                        : (isDark ? SiyaqColors.darkTextSecondary : const Color(0xFF94A3B8)),
                            size: 20,
                          ),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          tooltip: isCompleted
                              ? context.l10n.tooltipUnmarkDone
                              : context.l10n.tooltipMarkDone,
                          onPressed: () => _setTaskStatus(
                            context,
                            task,
                            selectedDate,
                            isCompleted ? 'pending' : 'completed',
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            task.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: (isCompleted || isSkipped)
                                  ? mutedColor
                                  : (isDark ? Colors.white : const Color(0xFF0F172A)),
                              decoration: isCompleted ? TextDecoration.lineThrough : null,
                              decorationColor: tealColor,
                              decorationThickness: 2.0,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isOverduePending) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            icon: Icon(Icons.check_rounded, size: 17, color: tealColor),
                            tooltip: isAr ? 'تم إنجازها' : 'Mark done',
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(5),
                            style: IconButton.styleFrom(
                              backgroundColor: tealColor.withValues(alpha: 0.16),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => _setTaskStatus(
                              context,
                              task,
                              selectedDate,
                              'completed',
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 17, color: Colors.redAccent),
                            tooltip: isAr ? 'لم تُنجز / تخطي' : 'Mark skipped',
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(5),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.redAccent.withValues(alpha: 0.14),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => _setTaskStatus(
                              context,
                              task,
                              selectedDate,
                              'skipped',
                            ),
                          ),
                        ] else if (isSkipped) ...[
                          const SizedBox(width: 4),
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => _setTaskStatus(
                              context,
                              task,
                              selectedDate,
                              'pending',
                            ),
                            child: Text(
                              isAr ? 'تراجع' : 'Undo',
                              style: TextStyle(fontSize: 10.5, color: amberColor, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (isCompleted)
                          _buildBadge(
                            context.l10n.badgeCompleted,
                            isDark ? SiyaqColors.accentTeal : const Color(0xFF0F766E),
                            isDark ? SiyaqColors.accentTeal.withValues(alpha: 0.15) : const Color(0xFFCCFBF1),
                          )
                        else if (isSkipped)
                          _buildBadge(
                            isAr ? 'لم تُنجز' : 'Not done',
                            isDark ? Colors.white60 : const Color(0xFF64748B),
                            isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                          )
                        else if (isOverduePending)
                          _buildBadge(
                            isAr ? 'فات وقتها • بانتظار تأكيدك' : 'Overdue • Confirm',
                            amberColor,
                            amberColor.withValues(alpha: isDark ? 0.18 : 0.16),
                          ),
                        if (task.isContinuation)
                          _buildBadge(
                            context.l10n.badgeContinuation,
                            isDark ? Colors.tealAccent : const Color(0xFF0F766E),
                            isDark ? Colors.tealAccent.withValues(alpha: 0.15) : const Color(0xFFCCFBF1),
                          ),
                        _buildBadge(
                          task.isFlexible ? context.l10n.badgeFlexible : context.l10n.badgeFixed,
                          (isCompleted || isSkipped)
                              ? mutedColor
                              : (task.isFlexible
                                  ? (isDark ? SiyaqColors.accentGold : const Color(0xFF92400E))
                                  : (isDark ? Colors.redAccent : const Color(0xFFB91C1C))),
                          (isCompleted || isSkipped)
                              ? (isDark ? Colors.white10 : const Color(0xFFF1F5F9))
                              : (task.isFlexible
                                  ? (isDark ? SiyaqColors.accentGold.withValues(alpha: 0.15) : const Color(0xFFFEF3C7))
                                  : (isDark ? Colors.redAccent.withValues(alpha: 0.15) : const Color(0xFFFEE2E2))),
                        ),
                        if (task.description.isNotEmpty)
                          Text(
                            task.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: (isCompleted || isSkipped)
                                  ? mutedColor
                                  : (isDark ? SiyaqColors.darkTextSecondary : const Color(0xFF64748B)),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(String text, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  // مساعدات رسم الأوقات والخطوط الزمنية المتجاوبة
  Widget _buildTimeColumn(String start, String end, bool isDark, bool isMobile, {bool isPast = false}) {
    final muted = isDark ? Colors.white38 : const Color(0xFF94A3B8);
    return SizedBox(
      width: isMobile ? 52 : 68,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            start, 
            style: TextStyle(
              fontSize: isMobile ? 10.5 : 12, 
              fontWeight: FontWeight.bold,
              color: isPast ? muted : (isDark ? Colors.white : const Color(0xFF0F172A)),
            ),
          ),
          Text(
            end,
            style: TextStyle(
              fontSize: isMobile ? 9.5 : 10.5,
              color: isPast ? muted : (isDark ? SiyaqColors.darkTextSecondary : SiyaqColors.lightTextSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineIndicator(Color color, {bool isDashed = false}) {
    return Column(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: isDashed ? Border.all(color: color, width: 1.2) : null,
          ),
        ),
        Container(
          width: 1.5,
          height: 38,
          color: color.withOpacity(0.3),
        ),
      ],
    );
  }
}
