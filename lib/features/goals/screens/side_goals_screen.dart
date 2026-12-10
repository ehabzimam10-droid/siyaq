import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/side_goal_item.dart';
import '../../../core/services/app_analytics_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../providers/side_goals_provider.dart';

class SideGoalsScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const SideGoalsScreen({
    super.key,
    this.initialTab = 0,
  });

  @override
  ConsumerState<SideGoalsScreen> createState() => _SideGoalsScreenState();
}

class _SideGoalsScreenState extends ConsumerState<SideGoalsScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final TabController _tabController;
  String _horizonFilter = 'all';
  String _archiveFilter = 'all'; // 'all' | 'goals' | 'tasks'
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    AppAnalyticsService.trackFeatureUsed('side_goals');
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  String _horizonLabel(String h, bool isAr) {
    switch (h) {
      case 'day':
        return isAr ? 'اليوم' : 'Today';
      case 'week':
        return isAr ? 'هذا الأسبوع' : 'This Week';
      case 'month':
        return isAr ? 'هذا الشهر' : 'This Month';
      case 'year':
        return isAr ? 'هذه السنة' : 'This Year';
      case 'custom':
        return isAr ? 'تاريخ محدد' : 'Target Date';
      default:
        return isAr ? 'مفتوح بدون وقت' : 'Open-ended';
    }
  }

  String _priorityLabel(String p, bool isAr) {
    switch (p) {
      case 'urgent':
        return isAr ? 'عاجل' : 'Urgent';
      case 'important':
        return isAr ? 'مهم' : 'Important';
      default:
        return isAr ? 'عادي' : 'Normal';
    }
  }

  Color _priorityColor(String p, bool isDark) {
    switch (p) {
      case 'urgent':
        return const Color(0xFFEF4444);
      case 'important':
        return isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
      default:
        return isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);
    }
  }

  Future<void> _openGoalSheet({SideGoalItem? existing}) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String horizon = existing?.horizon ?? 'open';
    String priority = existing?.priority ?? 'normal';
    String? targetDateIso = existing?.targetDateIso;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (sCtx, setSState) {
          final bottomInset = MediaQuery.of(sCtx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(26)),
                border: Border.all(
                  color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white24 : Colors.black12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      existing == null
                          ? (isAr
                              ? 'إضافة هدف أو مهمة مرنة'
                              : 'Add Flexible Goal / Task')
                          : (isAr ? 'تعديل الهدف' : 'Edit Goal'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleCtrl,
                      autofocus: existing == null,
                      maxLength: 160,
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      decoration: InputDecoration(
                        labelText: isAr ? 'عنوان الهدف أو المهمة' : 'Title',
                        hintText: isAr
                            ? 'مثال: إنهاء كتاب، تعلم مهارة جديدة، تجهيز ملف...'
                            : 'e.g. Finish book, learn a new skill...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 3,
                      maxLength: 500,
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      decoration: InputDecoration(
                        labelText: isAr
                            ? 'ملاحظات أو خطوات (اختياري)'
                            : 'Notes (Optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isAr ? 'المدة المستهدفة' : 'Target Timeframe',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        'open',
                        'day',
                        'week',
                        'month',
                        'year',
                        'custom',
                      ].map((h) {
                        final sel = horizon == h;
                        return ChoiceChip(
                          label: Text(_horizonLabel(h, isAr)),
                          selected: sel,
                          selectedColor:
                              accent.withValues(alpha: isDark ? 0.3 : 0.2),
                          onSelected: (_) async {
                            if (h == 'custom') {
                              final picked = await showDatePicker(
                                context: sCtx,
                                initialDate: DateTime.now()
                                    .add(const Duration(days: 7)),
                                firstDate: DateTime.now()
                                    .subtract(const Duration(days: 1)),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 3650)),
                              );
                              if (picked != null) {
                                setSState(() {
                                  horizon = 'custom';
                                  targetDateIso =
                                      DateFormat('yyyy-MM-dd').format(picked);
                                });
                              }
                            } else {
                              setSState(() {
                                horizon = h;
                                targetDateIso = null;
                              });
                            }
                          },
                        );
                      }).toList(),
                    ),
                    if (horizon == 'custom' && targetDateIso != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        isAr
                            ? 'التاريخ المستهدف: $targetDateIso'
                            : 'Target date: $targetDateIso',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: accent,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      isAr ? 'الأولوية' : 'Priority',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['normal', 'important', 'urgent'].map((p) {
                        final c = _priorityColor(p, isDark);
                        return ChoiceChip(
                          label: Text(_priorityLabel(p, isAr)),
                          selected: priority == p,
                          selectedColor: c.withValues(alpha: 0.28),
                          onSelected: (_) => setSState(() => priority = p),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor:
                            isDark ? const Color(0xFF0F172A) : Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        final clean = titleCtrl.text.trim();
                        if (clean.isEmpty) return;
                        final notifier = ref.read(sideGoalsProvider.notifier);
                        if (existing == null) {
                          await notifier.addGoal(
                            title: clean,
                            notes: notesCtrl.text.trim(),
                            horizon: horizon,
                            targetDateIso: targetDateIso,
                            priority: priority,
                          );
                        } else {
                          await notifier.updateGoal(
                            existing.copyWith(
                              title: clean,
                              notes: notesCtrl.text.trim().isEmpty
                                  ? null
                                  : notesCtrl.text.trim(),
                              clearNotes: notesCtrl.text.trim().isEmpty,
                              horizon: horizon,
                              targetDateIso: targetDateIso,
                              clearTargetDate: targetDateIso == null,
                              priority: priority,
                            ),
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.check_rounded, size: 19),
                      label: Text(
                        existing == null
                            ? (isAr ? 'حفظ الهدف' : 'Save Goal')
                            : (isAr ? 'حفظ التعديلات' : 'Save Changes'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    titleCtrl.dispose();
    notesCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
    final teal = isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);
    final goals = ref.watch(sideGoalsProvider);
    final activeGoals = goals.where((g) => !g.isCompleted).toList();
    final completedGoals = goals.where((g) => g.isCompleted).toList();

    return FluidBackground(
      isDark: isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: FloatingAppBar(
          scrollController: _scrollController,
          showBackButton: true,
          title: Text(
            isAr ? 'الأهداف المرنة وسجل الإنجازات' : 'Goals & Achievements',
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: accent,
          foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          onPressed: () => _openGoalSheet(),
          icon: const Icon(Icons.add_task_rounded),
          label: Text(
            isAr ? 'هدف جديد' : 'New Goal',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 86,
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SolariumGlassContainer(
                        padding: const EdgeInsets.all(4),
                        borderRadius: 18,
                        child: TabBar(
                          controller: _tabController,
                          indicatorSize: TabBarIndicatorSize.tab,
                          dividerColor: Colors.transparent,
                          indicator: BoxDecoration(
                            color: accent.withValues(
                                alpha: isDark ? 0.25 : 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          labelColor:
                              isDark ? Colors.white : const Color(0xFF0F172A),
                          unselectedLabelColor: isDark
                              ? Colors.white60
                              : const Color(0xFF64748B),
                          labelStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          tabs: [
                            Tab(
                              text: isAr
                                  ? '🎯 الأهداف النشطة (${activeGoals.length})'
                                  : '🎯 Active (${activeGoals.length})',
                            ),
                            Tab(
                              text: isAr
                                  ? '🏆 سجل الإنجازات'
                                  : '🏆 Completed Log',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildActiveTab(
                            activeGoals,
                            isDark: isDark,
                            isAr: isAr,
                            accent: accent,
                            teal: teal,
                          ),
                          _buildCompletedLogTab(
                            completedGoals,
                            isDark: isDark,
                            isAr: isAr,
                            accent: accent,
                            teal: teal,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveTab(
    List<SideGoalItem> activeGoals, {
    required bool isDark,
    required bool isAr,
    required Color accent,
    required Color teal,
  }) {
    final filtered = _horizonFilter == 'all'
        ? activeGoals
        : activeGoals.where((g) => g.horizon == _horizonFilter).toList();

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['all', 'open', 'day', 'week', 'month', 'year', 'custom']
                .map((h) {
              final label = h == 'all'
                  ? (isAr ? 'الكل (${activeGoals.length})' : 'All')
                  : _horizonLabel(h, isAr);
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: ChoiceChip(
                  label: Text(label, style: const TextStyle(fontSize: 12)),
                  selected: _horizonFilter == h,
                  selectedColor: accent.withValues(alpha: isDark ? 0.3 : 0.2),
                  onSelected: (_) => setState(() => _horizonFilter = h),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          SolariumGlassContainer(
            padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
            child: Column(
              children: [
                Icon(Icons.flag_rounded, size: 42, color: accent),
                const SizedBox(height: 10),
                Text(
                  isAr
                      ? 'لا توجد أهداف نشطة هنا بعد'
                      : 'No active goals here yet',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? 'أضف مهامك وأهدافك المرنة (اليوم، الأسبوع، الشهر، السنة أو مفتوحة بدون وقت) لتبقى أمامك حتى تنجزها.'
                      : 'Add open-ended or flexible-horizon goals that stay visible until you complete them.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          )
        else
          ...filtered.map((g) {
            final pColor = _priorityColor(g.priority, isDark);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SolariumGlassContainer(
                padding: const EdgeInsets.all(14),
                borderRadius: 20,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        await ref
                            .read(sideGoalsProvider.notifier)
                            .toggleCompleted(g.id);
                        if (!mounted) return;
                        SiyaqToast.show(
                          context,
                          isAr
                              ? 'أحسنت! نُقل الهدف إلى سجل الإنجازات 🏆'
                              : 'Great job! Moved to Completed Log 🏆',
                          type: SiyaqToastType.success,
                        );
                      },
                      child: Container(
                        width: 34,
                        height: 34,
                        margin: const EdgeInsetsDirectional.only(end: 10, top: 2),
                        decoration: BoxDecoration(
                          color: teal.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: teal.withValues(alpha: 0.55)),
                        ),
                        child: Icon(Icons.check_rounded, size: 19, color: teal),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          if (g.notes != null && g.notes!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              g.notes!,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF475569),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _pill(
                                g.horizon == 'custom' && g.targetDateIso != null
                                    ? '📅 ${g.targetDateIso}'
                                    : '⏳ ${_horizonLabel(g.horizon, isAr)}',
                                accent,
                                isDark,
                              ),
                              if (g.priority != 'normal')
                                _pill(
                                  _priorityLabel(g.priority, isAr),
                                  pColor,
                                  isDark,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert_rounded,
                        size: 20,
                        color: isDark ? Colors.white54 : const Color(0xFF64748B),
                      ),
                      onSelected: (v) {
                        if (v == 'edit') {
                          _openGoalSheet(existing: g);
                        } else if (v == 'delete') {
                          ref
                              .read(sideGoalsProvider.notifier)
                              .deleteGoal(g.id);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(isAr ? 'تعديل' : 'Edit'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            isAr ? 'حذف' : 'Delete',
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildCompletedLogTab(
    List<SideGoalItem> completedGoals, {
    required bool isDark,
    required bool isAr,
    required Color accent,
    required Color teal,
  }) {
    final schedule = ref.watch(scheduleProvider);
    final taskTitleById = <String, String>{};
    for (final t in schedule.allTasks) {
      final cleanId = (t.originalTaskId ?? t.id).replaceFirst(RegExp(r'_p[12]$'), '');
      taskTitleById[cleanId] = t.title;
      taskTitleById[t.id] = t.title;
    }

    // Build unified chronological archive of completed flexible goals + completed scheduled tasks
    final entries = <({
      String title,
      String subtitle,
      String dateSortKey,
      String dateDisplay,
      bool isGoal,
      String? goalId,
    })>[];

    for (final g in completedGoals) {
      final dt = DateTime.tryParse(g.completedAt ?? g.createdAt)?.toLocal();
      final dateKey = dt != null
          ? DateFormat('yyyy-MM-dd HH:mm').format(dt)
          : g.createdAt;
      final display = dt != null
          ? DateFormat('yyyy/MM/dd · hh:mm a', isAr ? 'ar' : 'en').format(dt)
          : '';
      entries.add((
        title: g.title,
        subtitle: _horizonLabel(g.horizon, isAr),
        dateSortKey: dateKey,
        dateDisplay: display,
        isGoal: true,
        goalId: g.id,
      ));
    }

    for (final dayEntry in schedule.taskCompletions.entries) {
      final dateStr = dayEntry.key;
      for (final taskEntry in dayEntry.value.entries) {
        if (taskEntry.value != 'completed') continue;
        final resolvedTitle = taskTitleById[taskEntry.key] ??
            (isAr ? 'مهمة منجزة في الجدول' : 'Completed Scheduled Task');
        entries.add((
          title: resolvedTitle,
          subtitle: isAr ? 'مهمة من الجدول اليومي' : 'Scheduled Task',
          dateSortKey: '$dateStr 12:00',
          dateDisplay: dateStr,
          isGoal: false,
          goalId: null,
        ));
      }
    }

    entries.sort((a, b) => b.dateSortKey.compareTo(a.dateSortKey));

    final filtered = entries.where((e) {
      if (_archiveFilter == 'goals' && !e.isGoal) return false;
      if (_archiveFilter == 'tasks' && e.isGoal) return false;
      if (_searchQuery.isNotEmpty &&
          !e.title.toLowerCase().contains(_searchQuery.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
      children: [
        SolariumGlassContainer(
          padding: const EdgeInsets.all(14),
          borderRadius: 20,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: teal.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.emoji_events_rounded, color: accent, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'إجمالي إنجازاتك المسجّلة: ${entries.length}'
                          : 'Total Achievements: ${entries.length}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr
                          ? 'أهداف مرنة: ${completedGoals.length} · مهام مجدولة: ${entries.length - completedGoals.length}'
                          : 'Flexible goals: ${completedGoals.length} · Scheduled tasks: ${entries.length - completedGoals.length}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? Colors.white60 : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v.trim()),
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded, size: 19),
            hintText: isAr ? 'ابحث في سجل إنجازاتك...' : 'Search achievements...',
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.white.withValues(alpha: 0.8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(isAr ? 'الكل' : 'All'),
              selected: _archiveFilter == 'all',
              selectedColor: teal.withValues(alpha: 0.25),
              onSelected: (_) => setState(() => _archiveFilter = 'all'),
            ),
            ChoiceChip(
              label: Text(isAr ? 'الأهداف المرنة' : 'Flexible Goals'),
              selected: _archiveFilter == 'goals',
              selectedColor: accent.withValues(alpha: 0.25),
              onSelected: (_) => setState(() => _archiveFilter = 'goals'),
            ),
            ChoiceChip(
              label: Text(isAr ? 'مهام الجدول' : 'Scheduled Tasks'),
              selected: _archiveFilter == 'tasks',
              selectedColor: teal.withValues(alpha: 0.25),
              onSelected: (_) => setState(() => _archiveFilter = 'tasks'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          SolariumGlassContainer(
            padding: const EdgeInsets.all(26),
            child: Center(
              child: Text(
                isAr
                    ? 'ستظهر هنا جميع المهام والأهداف التي أنجزتها لتتابع تقدمك ✨'
                    : 'Your completed goals and tasks will appear here ✨',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
            ),
          )
        else
          ...filtered.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SolariumGlassContainer(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                borderRadius: 18,
                child: Row(
                  children: [
                    Icon(
                      item.isGoal
                          ? Icons.workspace_premium_rounded
                          : Icons.check_circle_rounded,
                      color: item.isGoal ? accent : teal,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.subtitle} · ${item.dateDisplay}',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.white54
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (item.isGoal && item.goalId != null)
                      IconButton(
                        tooltip: isAr ? 'إعادة للنشطة' : 'Restore to Active',
                        icon: Icon(
                          Icons.restore_rounded,
                          size: 19,
                          color: isDark ? Colors.white60 : const Color(0xFF475569),
                        ),
                        onPressed: () => ref
                            .read(sideGoalsProvider.notifier)
                            .toggleCompleted(item.goalId!),
                      ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _pill(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
