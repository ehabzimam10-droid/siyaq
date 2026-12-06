import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/prayer_times.dart';
import '../../../core/models/special_day_profile.dart';
import '../../../core/models/task_item.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../../dashboard/widgets/task_addition_sheet.dart';
import '../providers/settings_provider.dart';
import '../widgets/weekly_timeline_geometry.dart';

/// Single-day 24-hour vertical timeline editor for a [SpecialDayProfile].
/// Displays 30-minute ticks, subtle prayer bands, visual prayer reaction
/// previews, tap-to-add on empty slots, and weekday import shortcuts.
class SpecialDayEditorScreen extends ConsumerStatefulWidget {
  final String specialDayId;
  final VoidCallback? onEditProfileMeta;

  const SpecialDayEditorScreen({
    super.key,
    required this.specialDayId,
    this.onEditProfileMeta,
  });

  @override
  ConsumerState<SpecialDayEditorScreen> createState() =>
      _SpecialDayEditorScreenState();
}

class _SpecialDayEditorScreenState
    extends ConsumerState<SpecialDayEditorScreen> {
  static const double _pxPerMinute = 1.65;
  static const double _dayHeight = 1440 * _pxPerMinute;
  static const double _timeAxisWidth = 56.0;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        // Jump nicely to 6:00 AM on open
        _scrollController.jumpTo(
          (6 * 60 * _pxPerMinute)
              .clamp(0.0, _scrollController.position.maxScrollExtent),
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  DateTime _referenceDateFor(SpecialDayProfile? profile) {
    if (profile != null && profile.dates.isNotEmpty) {
      final parsed = DateTime.tryParse(profile.dates.first);
      if (parsed != null) return DateTime(parsed.year, parsed.month, parsed.day);
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void _openAddTask({TimeOfDay? start, TimeOfDay? end}) {
    final refDate = _referenceDateFor(
      ref
          .read(scheduleProvider)
          .specialDays
          .where((p) => p.id == widget.specialDayId)
          .firstOrNull,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskAdditionSheet(
        initialDate: refDate,
        initialStartTime: start,
        initialEndTime: end,
        allowedTaskType: 'special_day',
        specialDayId: widget.specialDayId,
      ),
    );
  }

  void _openEditTask(TaskItem task) {
    final refDate = _referenceDateFor(
      ref
          .read(scheduleProvider)
          .specialDays
          .where((p) => p.id == widget.specialDayId)
          .firstOrNull,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskAdditionSheet(
        initialDate: refDate,
        taskToEdit: task,
        allowedTaskType: 'special_day',
        specialDayId: widget.specialDayId,
      ),
    );
  }

  void _showTaskActions(TaskItem task) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final startStr = DateFormat('hh:mm a').format(task.startTime);
    final endStr = DateFormat('hh:mm a').format(task.endTime);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Text(
                task.title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$startStr - $endStr',
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: Icon(
                  Icons.edit_rounded,
                  color: isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
                ),
                title: Text(isAr ? 'تعديل المهمة' : 'Edit Task'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openEditTask(task);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.copy_rounded,
                  color: isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
                ),
                title: Text(
                  isAr ? 'تكرار المهمة (بعد ساعة)' : 'Duplicate (+1 hour)',
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final dup = task.copyWith(
                    id: const Uuid().v4(),
                    startTime: task.startTime.add(const Duration(hours: 1)),
                    endTime: task.endTime.add(const Duration(hours: 1)),
                  );
                  await ref.read(scheduleProvider.notifier).addTask(dup);
                  if (mounted) {
                    SiyaqToast.show(
                      context,
                      isAr ? 'تم تكرار المهمة بنجاح' : 'Task duplicated',
                      type: SiyaqToastType.success,
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
                title: Text(
                  isAr ? 'حذف المهمة' : 'Delete Task',
                  style: const TextStyle(color: Colors.redAccent),
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await ref.read(scheduleProvider.notifier).deleteTask(task.id);
                  if (mounted) {
                    SiyaqToast.show(
                      context,
                      isAr ? 'تم حذف المهمة' : 'Task deleted',
                      type: SiyaqToastType.info,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openImportFromWeekdayDialog() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final profiles = ref.read(scheduleProvider).weeklyProfiles;
    if (profiles.isEmpty) return;

    String selectedRoutineId = profiles.first.id;
    int selectedWeekday = 6; // Saturday
    bool replaceExisting = false;

    String wdName(int wd) {
      switch (wd) {
        case 6:
          return isAr ? 'السبت' : 'Saturday';
        case 7:
          return isAr ? 'الأحد' : 'Sunday';
        case 1:
          return isAr ? 'الاثنين' : 'Monday';
        case 2:
          return isAr ? 'الثلاثاء' : 'Tuesday';
        case 3:
          return isAr ? 'الأربعاء' : 'Wednesday';
        case 4:
          return isAr ? 'الخميس' : 'Thursday';
        case 5:
        default:
          return isAr ? 'الجمعة' : 'Friday';
      }
    }

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final accent =
              isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
          final previewCount = ref
              .read(scheduleProvider.notifier)
              .tasksForRoutineWeekday(selectedRoutineId, selectedWeekday)
              .length;

          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              isAr ? 'استيراد مهام من جدول أسبوعي' : 'Import from Weekly Schedule',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isAr ? 'اختر الجدول الأسبوعي' : 'Select Weekly Schedule',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white70 : const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRoutineId,
                    dropdownColor:
                        isDark ? const Color(0xFF1E293B) : Colors.white,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                    iconEnabledColor:
                        isDark ? Colors.white70 : const Color(0xFF334155),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: profiles
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(p.name, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedRoutineId = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAr ? 'اختر اليوم' : 'Select Weekday',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white70 : const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: kOrderedWeekdays.map((wd) {
                      final active = wd == selectedWeekday;
                      return ChoiceChip(
                        label: Text(wdName(wd)),
                        selected: active,
                        selectedColor: accent.withValues(alpha: 0.25),
                        onSelected: (_) =>
                            setDialogState(() => selectedWeekday = wd),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAr
                        ? 'عدد المهام المتاحة للاستيراد: $previewCount'
                        : 'Tasks available to import: $previewCount',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: replaceExisting,
                    activeTrackColor: accent,
                    title: Text(
                      isAr
                          ? 'استبدال المهام الحالية في هذا اليوم'
                          : 'Replace existing tasks',
                      style: const TextStyle(fontSize: 13),
                    ),
                    onChanged: (v) =>
                        setDialogState(() => replaceExisting = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: Text(context.l10n.cancelAction),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor:
                      isDark ? const Color(0xFF0F172A) : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: previewCount == 0
                    ? null
                    : () async {
                        final added = await ref
                            .read(scheduleProvider.notifier)
                            .importWeekdayToSpecialDay(
                              specialDayId: widget.specialDayId,
                              sourceRoutineId: selectedRoutineId,
                              sourceWeekday: selectedWeekday,
                              replaceExisting: replaceExisting,
                            );
                        if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                        if (mounted) {
                          SiyaqToast.show(
                            context,
                            isAr
                                ? 'تم استيراد $added مهام إلى اليوم المميز ✨'
                                : 'Imported $added tasks ✨',
                            type: SiyaqToastType.success,
                          );
                        }
                      },
                child: Text(isAr ? 'استيراد' : 'Import'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmClearDay() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(isAr ? 'مسح مهام اليوم؟' : 'Clear day tasks?'),
        content: Text(
          isAr
              ? 'سيتم حذف جميع المهام الموجودة داخل هذا اليوم المميز.'
              : 'All tasks in this special day will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.cancelAction),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'مسح' : 'Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final count = await ref
          .read(scheduleProvider.notifier)
          .clearTasksForSpecialDay(widget.specialDayId);
      if (mounted) {
        SiyaqToast.show(
          context,
          isAr ? 'تم مسح $count مهام' : 'Cleared $count tasks',
          type: SiyaqToastType.info,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final settings = ref.watch(settingsProvider);
    final scheduleState = ref.watch(scheduleProvider);
    final profile = scheduleState.specialDays
        .where((p) => p.id == widget.specialDayId)
        .firstOrNull;

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(isAr ? 'اليوم المميز غير موجود' : 'Special day not found'),
        ),
      );
    }

    final refDate = _referenceDateFor(profile);
    final prayerAsync = ref.watch(prayerTimesProvider(refDate));
    final PrayerTimes? prayers = prayerAsync.asData?.value;

    // Map Special Day tasks onto dayIndex 0 (weekday 6) so WeeklyTimelineGeometry
    // computes exact prayer bands, pause/shift/cancel segments, and non-overlapping lanes.
    final rawTasks =
        ref.read(scheduleProvider.notifier).tasksForSpecialDay(profile.id);
    final virtualTasks = rawTasks
        .map((t) => t.copyWith(weekday: 6))
        .toList();

    final prayerBands = WeeklyTimelineGeometry.buildPrayerBands(
      prayersByWeekday: {6: prayers},
      prayerConfigs: settings.prayerConfigs,
    );
    final visuals = WeeklyTimelineGeometry.buildTaskVisuals(
      routineTasks: virtualTasks,
      prayerBands: prayerBands,
    );

    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
    final summary = profile.summaryLabel(
      calendarType: settings.calendarType,
      isArabic: isAr,
      hijriOffsetDays: settings.hijriOffsetDays,
      hijriAutoAdjust: settings.hijriAutoAdjust,
    );

    return FluidBackground(
      isDark: isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: FloatingAppBar(
          scrollController: _scrollController,
          showBackButton: true,
          title: Text(
            profile.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: accent,
          foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: Text(
            isAr ? 'إضافة مهمة' : 'Add Task',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          onPressed: () => _openAddTask(),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                children: [
                  // Top info & quick action bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                    child: SolariumGlassContainer(
                      margin: EdgeInsets.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 17,
                                color: isDark
                                    ? SiyaqColors.accentTeal
                                    : const Color(0xFF0D9488),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  summary,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white70
                                        : const Color(0xFF334155),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isAr
                                      ? '${rawTasks.length} مهام'
                                      : '${rawTasks.length} tasks',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _actionChip(
                                icon: Icons.download_rounded,
                                label: isAr
                                    ? 'استيراد من يوم أسبوعي'
                                    : 'Import Weekday',
                                color: isDark
                                    ? SiyaqColors.accentTeal
                                    : const Color(0xFF0D9488),
                                isDark: isDark,
                                onTap: _openImportFromWeekdayDialog,
                              ),
                              if (widget.onEditProfileMeta != null)
                                _actionChip(
                                  icon: Icons.event_repeat_rounded,
                                  label: isAr
                                      ? 'التواريخ والتكرار'
                                      : 'Dates & Repeat',
                                  color: accent,
                                  isDark: isDark,
                                  onTap: widget.onEditProfileMeta!,
                                ),
                              if (rawTasks.isNotEmpty)
                                _actionChip(
                                  icon: Icons.delete_sweep_rounded,
                                  label: isAr ? 'مسح اليوم' : 'Clear',
                                  color: Colors.redAccent,
                                  isDark: isDark,
                                  onTap: _confirmClearDay,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 24-hour vertical timeline
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 96),
                      child: SolariumGlassContainer(
                        margin: EdgeInsets.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final trackWidth = math.max(
                              160.0,
                              constraints.maxWidth - _timeAxisWidth - 8,
                            );
                            return SizedBox(
                              height: _dayHeight,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Hour labels column
                                  SizedBox(
                                    width: _timeAxisWidth,
                                    height: _dayHeight,
                                    child: Stack(
                                      children: [
                                        for (int h = 0; h < 24; h++)
                                          Positioned(
                                            top: math.max(
                                              0,
                                              h * 60 * _pxPerMinute - 7,
                                            ),
                                            left: 0,
                                            right: 4,
                                            child: Text(
                                              _formatHour(h, isAr),
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: isDark
                                                    ? Colors.white54
                                                    : const Color(0xFF64748B),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  // Main interactive timeline track
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTapUp: (details) {
                                        final localY =
                                            details.localPosition.dy;
                                        final rawMin =
                                            (localY / _pxPerMinute).round();
                                        final snapped =
                                            ((rawMin / 30).floor() * 30)
                                                .clamp(0, 1410);
                                        final endMin =
                                            (snapped + 60).clamp(30, 1439);
                                        _openAddTask(
                                          start: TimeOfDay(
                                            hour: snapped ~/ 60,
                                            minute: snapped % 60,
                                          ),
                                          end: TimeOfDay(
                                            hour: endMin ~/ 60,
                                            minute: endMin % 60,
                                          ),
                                        );
                                      },
                                      child: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          // 30-min grid lines
                                          for (int slot = 0; slot < 48; slot++)
                                            Positioned(
                                              top: slot * 30 * _pxPerMinute,
                                              left: 0,
                                              right: 0,
                                              child: Container(
                                                height: slot.isEven ? 1.0 : 0.6,
                                                color: isDark
                                                    ? Colors.white.withValues(
                                                        alpha: slot.isEven
                                                            ? 0.11
                                                            : 0.05,
                                                      )
                                                    : const Color(0xFF94A3B8)
                                                        .withValues(
                                                        alpha: slot.isEven
                                                            ? 0.25
                                                            : 0.12,
                                                      ),
                                              ),
                                            ),

                                          // Subtle prayer bands
                                          for (final band in prayerBands)
                                            Positioned(
                                              top: band.startMinOfDay *
                                                  _pxPerMinute,
                                              left: 0,
                                              right: 0,
                                              height: math.max(
                                                18.0,
                                                (band.endMinOfDay -
                                                        band.startMinOfDay) *
                                                    _pxPerMinute,
                                              ),
                                              child: IgnorePointer(
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: (isDark
                                                            ? SiyaqColors
                                                                .accentTeal
                                                            : const Color(
                                                                0xFF0D9488))
                                                        .withValues(
                                                      alpha:
                                                          isDark ? 0.13 : 0.11,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    border: Border.all(
                                                      color: (isDark
                                                              ? SiyaqColors
                                                                  .accentTeal
                                                              : const Color(
                                                                  0xFF0D9488))
                                                          .withValues(
                                                        alpha: 0.3,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.mosque_rounded,
                                                        size: 11,
                                                        color: isDark
                                                            ? SiyaqColors
                                                                .accentTeal
                                                            : const Color(
                                                                0xFF0F766E),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Expanded(
                                                        child: Text(
                                                          '${isAr ? band.nameAr : band.nameEn} · ${DateFormat('hh:mm a').format(band.startTime)}',
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: isDark
                                                                ? SiyaqColors
                                                                    .accentTeal
                                                                : const Color(
                                                                    0xFF0F766E),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),

                                          // Real Special Day task visuals
                                          for (final visual in visuals)
                                            ..._buildVisualSegments(
                                              visual: visual,
                                              trackWidth: trackWidth,
                                              isDark: isDark,
                                              isAr: isAr,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildVisualSegments({
    required TimelineTaskVisual visual,
    required double trackWidth,
    required bool isDark,
    required bool isAr,
  }) {
    final task = visual.originalTask;
    final laneWidth = trackWidth / visual.laneCount;
    final left = visual.laneIndex * laneWidth + 3;
    final width = math.max(44.0, laneWidth - 6);

    final baseColor = task.isSleepTime
        ? (isDark ? Colors.indigoAccent : const Color(0xFF4338CA))
        : (task.isFlexible
            ? (isDark ? SiyaqColors.accentGold : const Color(0xFFD97706))
            : Colors.redAccent);

    final widgets = <Widget>[];
    bool showedTitle = false;

    for (final seg in visual.segments) {
      final startDay = seg.startMinOfWeek.clamp(0, 1440);
      final endDay = seg.endMinOfWeek.clamp(0, 1440);
      if (endDay <= startDay) continue;

      final top = startDay * _pxPerMinute;
      final height = math.max(24.0, (endDay - startDay) * _pxPerMinute);

      final isPaused = seg.kind == TimelineSegmentKind.pausedForPrayer;
      final isGhost = seg.kind == TimelineSegmentKind.ghostOriginal;
      final isCancelled = seg.kind == TimelineSegmentKind.cancelled;

      final Color bgColor;
      final Color borderColor;
      if (isPaused) {
        bgColor = isDark
            ? Colors.white.withValues(alpha: 0.09)
            : const Color(0xFFE2E8F0);
        borderColor = isDark ? Colors.white24 : const Color(0xFF94A3B8);
      } else if (isGhost) {
        bgColor = baseColor.withValues(alpha: 0.08);
        borderColor = baseColor.withValues(alpha: 0.35);
      } else if (isCancelled) {
        bgColor = Colors.redAccent.withValues(alpha: isDark ? 0.16 : 0.12);
        borderColor = Colors.redAccent.withValues(alpha: 0.55);
      } else {
        bgColor = baseColor.withValues(alpha: isDark ? 0.24 : 0.16);
        borderColor = baseColor.withValues(alpha: 0.72);
      }

      final showHeader = !showedTitle && !isPaused && !isGhost;
      if (showHeader) showedTitle = true;

      widgets.add(
        Positioned(
          top: top,
          left: left,
          width: width,
          height: height,
          child: GestureDetector(
            onTap: () => _showTaskActions(task),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: borderColor, width: 1.2),
              ),
              child: showHeader
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          task.title,
                          maxLines: height > 52 ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                            decoration: isCancelled
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (height >= 40)
                          Text(
                            '${DateFormat('hh:mm a').format(task.startTime)} - ${DateFormat('hh:mm a').format(task.endTime)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF475569),
                            ),
                          ),
                      ],
                    )
                  : Center(
                      child: Text(
                        isPaused
                            ? (isAr ? 'توقف للصلاة' : 'Paused for prayer')
                            : isGhost
                                ? (isAr ? 'الوقت الأصلي' : 'Original slot')
                                : task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.white60
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.16 : 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatHour(int hour, bool isAr) {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final suffix = hour < 12 ? (isAr ? 'ص' : 'AM') : (isAr ? 'م' : 'PM');
    return '$h12 $suffix';
  }
}
