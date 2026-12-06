import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/prayer_times.dart';
import '../../../core/models/task_item.dart';
import '../../../core/models/weekly_schedule_profile.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/clone_conflict_dialog.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_dropdown.dart';
import '../../../core/widgets/weekday_multi_selector.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../../dashboard/widgets/task_addition_sheet.dart';
import '../providers/settings_provider.dart';
import '../widgets/weekly_calendar_grid_view.dart';
import '../widgets/weekly_continuous_timeline_view.dart';
import '../widgets/weekly_timeline_geometry.dart';

class WeeklyScheduleManager extends ConsumerStatefulWidget {
  final String routineId;
  final String? routineName;
  final bool initialCalendarMode;

  const WeeklyScheduleManager({
    super.key,
    this.routineId = WeeklyScheduleProfile.defaultPrimaryId,
    this.routineName,
    this.initialCalendarMode = false,
  });

  @override
  ConsumerState<WeeklyScheduleManager> createState() =>
      _WeeklyScheduleManagerState();
}

class _WeeklyScheduleManagerState extends ConsumerState<WeeklyScheduleManager> {
  final GlobalKey<WeeklyContinuousTimelineViewState> _timelineKey =
      GlobalKey<WeeklyContinuousTimelineViewState>();

  late bool _isCalendarMode;
  late int _initialDayIndex;

  @override
  void initState() {
    super.initState();
    _isCalendarMode = widget.initialCalendarMode;
    _initialDayIndex = dayIndexForWeekday(DateTime.now().weekday);
  }

  String _weekdayLabel(BuildContext context, int weekday) =>
      WeekdayMultiSelector.labelFor(context, weekday);

  void _openAddTaskForDay(int weekday, {TimeOfDay? startTime}) {
    TimeOfDay? endTime;
    if (startTime != null) {
      final endTotalMin = (startTime.hour * 60 + startTime.minute + 60) % 1440;
      endTime = TimeOfDay(hour: endTotalMin ~/ 60, minute: endTotalMin % 60);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return TaskAdditionSheet(
          initialDate: DateTime.now(),
          initialStartTime: startTime,
          initialEndTime: endTime,
          allowedTaskType: 'weekly_routine',
          fixedWeekday: weekday,
          allowMultiWeekdaySelection: true,
          routineId: widget.routineId,
        );
      },
    );
  }

  void _editTaskForDay(TaskItem task, int weekday) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return TaskAdditionSheet(
          initialDate: DateTime.now(),
          allowedTaskType: 'weekly_routine',
          fixedWeekday: weekday,
          taskToEdit: task,
          routineId: widget.routineId,
        );
      },
    );
  }

  void _showTaskActionSheet(
    TaskItem task,
    int weekday,
    TimelineTaskVisual visual,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
    final timeStr =
        '${task.startTime.hour.toString().padLeft(2, '0')}:${task.startTime.minute.toString().padLeft(2, '0')} - ${task.endTime.hour.toString().padLeft(2, '0')}:${task.endTime.minute.toString().padLeft(2, '0')}';
    final note = isAr ? visual.reactionNoteAr : visual.reactionNoteEn;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFA0E1524) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.black12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (task.isSleepTime
                              ? Colors.indigoAccent
                              : accent)
                          .withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      task.isSleepTime
                          ? Icons.bedtime_rounded
                          : Icons.task_alt_rounded,
                      color: task.isSleepTime ? Colors.indigoAccent : accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_weekdayLabel(context, weekday)} · $timeStr',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark
                                ? Colors.white60
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark
                            ? SiyaqColors.accentTeal
                            : const Color(0xFF0D9488))
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    note,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? SiyaqColors.accentTeal
                          : const Color(0xFF0F766E),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        _editTaskForDay(task, weekday);
                      },
                      icon: Icon(Icons.edit_outlined, size: 17, color: accent),
                      label: Text(
                        isAr ? 'تعديل' : 'Edit',
                        style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        _showCopySingleTaskDialog(task, weekday);
                      },
                      icon: Icon(
                        Icons.copy_all_rounded,
                        size: 17,
                        color: isDark
                            ? Colors.lightBlueAccent
                            : const Color(0xFF0284C7),
                      ),
                      label: Text(
                        isAr ? 'نسخ لأيام' : 'Copy',
                        style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: isAr ? 'حذف المهمة' : 'Delete task',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.redAccent.withValues(alpha: 0.14),
                      foregroundColor: Colors.redAccent,
                    ),
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      ref.read(scheduleProvider.notifier).deleteTask(task.id);
                      SiyaqToast.show(
                        context,
                        isAr
                            ? 'تمت إزالة المهمة الروتينية'
                            : 'Routine task removed',
                        type: SiyaqToastType.info,
                      );
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCopySingleTaskDialog(TaskItem task, int sourceWeekday) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    Set<int> targetDays = {};
    bool skipConflicts = true;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final timeStr =
                '${task.startTime.hour.toString().padLeft(2, '0')}:${task.startTime.minute.toString().padLeft(2, '0')} - ${task.endTime.hour.toString().padLeft(2, '0')}:${task.endTime.minute.toString().padLeft(2, '0')}';

            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                isAr ? 'نسخ المهمة لأيام أخرى' : 'Copy Task to Other Days',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? Colors.white12
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            timeStr,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isAr
                          ? 'اختر الأيام المستهدفة (${targetDays.length})'
                          : 'Select target days (${targetDays.length})',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    WeekdayMultiSelector(
                      selectedWeekdays: targetDays,
                      disabledWeekdays: {sourceWeekday},
                      onChanged: (next) =>
                          setDialogState(() => targetDays = next),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: skipConflicts,
                      activeTrackColor: SiyaqColors.accentGold,
                      title: Text(
                        isAr
                            ? 'تخطي اليوم إذا تعارض الوقت'
                            : 'Skip day on time conflict',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF334155),
                        ),
                      ),
                      onChanged: (v) =>
                          setDialogState(() => skipConflicts = v),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(context.l10n.cancelAction),
                ),
                ElevatedButton.icon(
                  onPressed: targetDays.isEmpty
                      ? null
                      : () async {
                          final notifier = ref.read(scheduleProvider.notifier);
                          final ordered = WeekdayMultiSelector.orderedWeekdays
                              .where(targetDays.contains)
                              .toList();
                          int copiedDays = 0;
                          int skippedDays = 0;

                          for (final day in ordered) {
                            final analysis = notifier.analyzeCloneOperation(
                              incomingTasks: [task],
                              targetTaskType: 'weekly_routine',
                              targetWeekday: day,
                              targetRoutineId: widget.routineId,
                            );
                            final nonDup = analysis['nonDuplicateIncoming']
                                as List<TaskItem>;
                            final existing = analysis['existingTargetTasks']
                                as List<TaskItem>;
                            if (nonDup.isEmpty) {
                              skippedDays++;
                              continue;
                            }
                            final added = await notifier.executeCloneTasks(
                              nonDuplicateIncoming: nonDup,
                              existingTargetTasks: existing,
                              targetTaskType: 'weekly_routine',
                              targetWeekday: day,
                              targetRoutineId: widget.routineId,
                              mode: skipConflicts ? 'skip_conflicts' : 'add_all',
                            );
                            if (added > 0) {
                              copiedDays++;
                            } else {
                              skippedDays++;
                            }
                          }

                          if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                          if (!mounted) return;
                          if (copiedDays > 0) {
                            SiyaqToast.show(
                              context,
                              isAr
                                  ? (skippedDays > 0
                                      ? 'تم نسخ المهمة إلى $copiedDays أيام (وتخطي $skippedDays لتطابق أو تعارض) 📌'
                                      : 'تم نسخ المهمة إلى $copiedDays أيام بنجاح! 📌')
                                  : (skippedDays > 0
                                      ? 'Copied to $copiedDays days ($skippedDays skipped) 📌'
                                      : 'Copied task to $copiedDays days! 📌'),
                              type: SiyaqToastType.success,
                            );
                          } else {
                            SiyaqToast.show(
                              context,
                              isAr
                                  ? 'لم يتم النسخ: المهمة موجودة أو متعارضة في الأيام المختارة'
                                  : 'Not copied: duplicate or conflicting times on selected days',
                              type: SiyaqToastType.warning,
                            );
                          }
                        },
                  icon: const Icon(Icons.copy_all_rounded, size: 18),
                  label: Text(isAr ? 'نسخ للمختارة' : 'Copy to Selected'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SiyaqColors.accentGold,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showPushDayToOthersDialog(
    int sourceWeekday,
    List<TaskItem> sourceTasks,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    Set<int> targetDays = {};
    String mode = 'skip_conflicts';

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                isAr
                    ? 'تعميم جدول ${_weekdayLabel(context, sourceWeekday)}'
                    : 'Copy ${_weekdayLabel(context, sourceWeekday)} to Days',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'اختر الأيام التي تريد نسخ مهام هذا اليوم (${sourceTasks.length}) إليها:'
                          : 'Select days to copy this day’s ${sourceTasks.length} routines to:',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: isDark
                            ? Colors.white70
                            : const Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 10),
                    WeekdayMultiSelector(
                      selectedWeekdays: targetDays,
                      disabledWeekdays: {sourceWeekday},
                      onChanged: (next) =>
                          setDialogState(() => targetDays = next),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isAr
                          ? 'عند وجود مهام في اليوم المستهدف:'
                          : 'If target day has tasks:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                        color: isDark
                            ? Colors.white70
                            : const Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SolariumGlassDropdown<String>(
                      value: mode,
                      items: [
                        SolariumDropdownItem(
                          value: 'skip_conflicts',
                          label: isAr
                              ? 'دمج وتخطي المتعارض'
                              : 'Merge & skip conflicts',
                        ),
                        SolariumDropdownItem(
                          value: 'add_all',
                          label: isAr
                              ? 'دمج الكل حتى مع التعارض'
                              : 'Merge all (keep conflicts)',
                        ),
                        SolariumDropdownItem(
                          value: 'replace',
                          label: isAr
                              ? 'استبدال جدول اليوم بالكامل'
                              : 'Replace target day completely',
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => mode = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(context.l10n.cancelAction),
                ),
                ElevatedButton.icon(
                  onPressed: targetDays.isEmpty
                      ? null
                      : () async {
                          final notifier = ref.read(scheduleProvider.notifier);
                          final ordered = WeekdayMultiSelector.orderedWeekdays
                              .where(targetDays.contains)
                              .toList();
                          int totalAdded = 0;
                          int updatedDays = 0;

                          for (final day in ordered) {
                            final analysis = notifier.analyzeCloneOperation(
                              incomingTasks: sourceTasks,
                              targetTaskType: 'weekly_routine',
                              targetWeekday: day,
                              targetRoutineId: widget.routineId,
                            );
                            final nonDup = analysis['nonDuplicateIncoming']
                                as List<TaskItem>;
                            final existing = analysis['existingTargetTasks']
                                as List<TaskItem>;
                            if (nonDup.isEmpty && mode != 'replace') continue;
                            final added = await notifier.executeCloneTasks(
                              nonDuplicateIncoming:
                                  mode == 'replace' ? sourceTasks : nonDup,
                              existingTargetTasks: existing,
                              targetTaskType: 'weekly_routine',
                              targetWeekday: day,
                              targetRoutineId: widget.routineId,
                              mode: mode,
                            );
                            if (added > 0) {
                              totalAdded += added;
                              updatedDays++;
                            }
                          }

                          if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                          if (!mounted) return;
                          SiyaqToast.show(
                            context,
                            updatedDays > 0
                                ? (isAr
                                    ? 'تم نسخ $totalAdded مهام إلى $updatedDays أيام بنجاح! ✨'
                                    : 'Copied $totalAdded tasks to $updatedDays days! ✨')
                                : (isAr
                                    ? 'الأيام المختارة مطابقة بالفعل'
                                    : 'Selected days already match'),
                            type: updatedDays > 0
                                ? SiyaqToastType.success
                                : SiyaqToastType.info,
                          );
                        },
                  icon: const Icon(Icons.done_all_rounded, size: 18),
                  label: Text(isAr ? 'تطبيق على المختارة' : 'Apply to Selected'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SiyaqColors.accentGold,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showCopyScheduleDialog(int targetWeekday) {
    int sourceWeekday =
        kOrderedWeekdays.firstWhere((wd) => wd != targetWeekday);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final isAr = context.isArabic;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                l10n.weeklyCopyDialogTitle,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.weeklyCopyDialogDesc,
                    style: TextStyle(
                      color: isDark ? Colors.white70 : const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SolariumGlassDropdown<int>(
                    value: sourceWeekday,
                    items: kOrderedWeekdays
                        .where((wd) => wd != targetWeekday)
                        .map(
                          (wd) => SolariumDropdownItem<int>(
                            value: wd,
                            label: _weekdayLabel(context, wd),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => sourceWeekday = val);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(l10n.cancelAction),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final allTasks = ref.read(scheduleProvider).allTasks;
                    final sourceTasks = allTasks
                        .where((t) =>
                            t.taskType == 'weekly_routine' &&
                            (t.routineId ??
                                    WeeklyScheduleProfile.defaultPrimaryId) ==
                                widget.routineId &&
                            t.weekday == sourceWeekday)
                        .toList();
                    if (sourceTasks.isEmpty) {
                      SiyaqToast.show(
                        context,
                        isAr
                            ? 'اليوم المختار لا يحتوي على أي مهام روتينية لنسخها'
                            : 'Selected day has no routine tasks to copy',
                        type: SiyaqToastType.warning,
                      );
                      return;
                    }

                    final scheduleNotifier = ref.read(scheduleProvider.notifier);
                    final analysis = scheduleNotifier.analyzeCloneOperation(
                      incomingTasks: sourceTasks,
                      targetTaskType: 'weekly_routine',
                      targetWeekday: targetWeekday,
                      targetRoutineId: widget.routineId,
                    );

                    final nonDuplicate =
                        analysis['nonDuplicateIncoming'] as List<TaskItem>;
                    final existing =
                        analysis['existingTargetTasks'] as List<TaskItem>;
                    final conflicting =
                        analysis['conflictingIncoming'] as List<TaskItem>;

                    if (nonDuplicate.isEmpty) {
                      Navigator.of(dialogCtx).pop();
                      SiyaqToast.show(
                        context,
                        isAr
                            ? 'جميع مهام هذا اليوم متطابقة وموجودة بالفعل'
                            : 'All tasks from that day already match this schedule',
                        type: SiyaqToastType.info,
                      );
                      return;
                    }

                    Navigator.of(dialogCtx).pop();

                    if (conflicting.isNotEmpty) {
                      final mode = await CloneConflictDialog.show(
                        context,
                        conflictingCount: conflicting.length,
                        totalIncomingCount: nonDuplicate.length,
                      );
                      if (mode == null) return;
                      final count = await scheduleNotifier.executeCloneTasks(
                        nonDuplicateIncoming: nonDuplicate,
                        existingTargetTasks: existing,
                        targetTaskType: 'weekly_routine',
                        targetWeekday: targetWeekday,
                        targetRoutineId: widget.routineId,
                        mode: mode,
                      );
                      if (!mounted) return;
                      SiyaqToast.show(
                        context,
                        isAr
                            ? 'تم استيراد $count مهام بنجاح! ✨'
                            : 'Imported $count tasks! ✨',
                        type: SiyaqToastType.success,
                      );
                    } else {
                      final count = await scheduleNotifier.executeCloneTasks(
                        nonDuplicateIncoming: nonDuplicate,
                        existingTargetTasks: existing,
                        targetTaskType: 'weekly_routine',
                        targetWeekday: targetWeekday,
                        targetRoutineId: widget.routineId,
                        mode: 'add_all',
                      );
                      if (!mounted) return;
                      SiyaqToast.show(
                        context,
                        isAr
                            ? 'تم استيراد $count مهام بنجاح! 📌'
                            : 'Imported $count tasks! 📌',
                        type: SiyaqToastType.success,
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(l10n.weeklyImportConfirm),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SiyaqColors.accentGold,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmClearDay(int weekday, int count) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final dayName = _weekdayLabel(context, weekday);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          isAr ? 'مسح جدول $dayName؟' : 'Clear $dayName routines?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 17,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        content: Text(
          isAr
              ? 'سيتم حذف جميع المهام الروتينية ($count) ليوم $dayName فقط.'
              : 'All $count routine tasks for $dayName will be removed.',
          style: TextStyle(
            color: isDark ? Colors.white70 : const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.cancelAction),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(isAr ? 'مسح الكل' : 'Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final removed = await ref
          .read(scheduleProvider.notifier)
          .clearRoutineForWeekday(weekday, routineId: widget.routineId);
      if (mounted && removed > 0) {
        SiyaqToast.show(
          context,
          isAr
              ? 'تم مسح $removed مهام من يوم $dayName'
              : 'Cleared $removed tasks from $dayName',
          type: SiyaqToastType.info,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final scheduleState = ref.watch(scheduleProvider);
    final settings = ref.watch(settingsProvider);
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    // Real user routine tasks ONLY (never synthetic prayers or free time!)
    final routineTasks = scheduleState.allTasks
        .where(
          (t) =>
              t.taskType == 'weekly_routine' &&
              (t.routineId ?? WeeklyScheduleProfile.defaultPrimaryId) ==
                  widget.routineId,
        )
        .toList();

    // Watch prayer times for each of the 7 upcoming weekdays
    final prayersByWeekday = <int, PrayerTimes?>{};
    for (final wd in kOrderedWeekdays) {
      final date = nextDateForWeekday(wd);
      prayersByWeekday[wd] = ref.watch(prayerTimesProvider(date)).value;
    }

    final prayerBands = WeeklyTimelineGeometry.buildPrayerBands(
      prayersByWeekday: prayersByWeekday,
      prayerConfigs: settings.prayerConfigs,
    );
    final taskVisuals = WeeklyTimelineGeometry.buildTaskVisuals(
      routineTasks: routineTasks,
      prayerBands: prayerBands,
    );

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddTaskForDay(weekdayForDayIndex(_initialDayIndex)),
        backgroundColor: accent,
        foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.l10n.weeklyAddRoutineBtn),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [SiyaqColors.darkBgGradientStart, SiyaqColors.darkBgGradientEnd]
                : [SiyaqColors.lightBgGradientStart, SiyaqColors.lightBgGradientEnd],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Responsive Header + View Switcher (Timeline | Week Calendar)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back_ios_new,
                        size: 20,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      tooltip: isAr ? 'رجوع' : 'Back',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        widget.routineName ?? context.l10n.weeklyTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _modeChip(
                            label: isAr ? 'الخط الزمني' : 'Timeline',
                            icon: Icons.view_stream_rounded,
                            selected: !_isCalendarMode,
                            accent: accent,
                            isDark: isDark,
                            onTap: () => setState(() => _isCalendarMode = false),
                          ),
                          _modeChip(
                            label: isAr ? 'التقويم' : 'Week',
                            icon: Icons.calendar_view_week_rounded,
                            selected: _isCalendarMode,
                            accent: accent,
                            isDark: isDark,
                            onTap: () => setState(() => _isCalendarMode = true),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Main View: Continuous 7-Day Timeline OR Weekly Calendar Grid
              Expanded(
                child: _isCalendarMode
                    ? WeeklyCalendarGridView(
                        routineTasks: routineTasks,
                        prayerBands: prayerBands,
                        taskVisuals: taskVisuals,
                        onTapDayHeader: (dayIdx) {
                          setState(() {
                            _initialDayIndex = dayIdx;
                            _isCalendarMode = false;
                          });
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            _timelineKey.currentState?.jumpToDay(dayIdx);
                          });
                        },
                        onTapTask: _showTaskActionSheet,
                        onTapEmptyCell: (wd, start) =>
                            _openAddTaskForDay(wd, startTime: start),
                      )
                    : WeeklyContinuousTimelineView(
                        key: _timelineKey,
                        routineTasks: routineTasks,
                        prayerBands: prayerBands,
                        taskVisuals: taskVisuals,
                        initialDayIndex: _initialDayIndex,
                        onAddTask: (wd, start) =>
                            _openAddTaskForDay(wd, startTime: start),
                        onTapTask: _showTaskActionSheet,
                        onPushDay: _showPushDayToOthersDialog,
                        onImportDay: _showCopyScheduleDialog,
                        onClearDay: _confirmClearDay,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeChip({
    required String label,
    required IconData icon,
    required bool selected,
    required Color accent,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? accent : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected
                  ? (isDark ? const Color(0xFF0F172A) : Colors.white)
                  : (isDark ? Colors.white60 : const Color(0xFF64748B)),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                color: selected
                    ? (isDark ? const Color(0xFF0F172A) : Colors.white)
                    : (isDark ? Colors.white70 : const Color(0xFF475569)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
