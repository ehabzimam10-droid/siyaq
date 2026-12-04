import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/theme/colors.dart';
import '../../../core/models/prayer_times.dart';
import '../../../core/models/weekly_schedule_profile.dart';
import '../../../core/services/schedule_adjuster.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../../core/widgets/solarium_glass_dropdown.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/clone_conflict_dialog.dart';
import '../../../core/widgets/weekday_multi_selector.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../../dashboard/widgets/task_addition_sheet.dart';
import '../../settings/providers/settings_provider.dart';
import '../../../core/models/task_item.dart';

class WeeklyScheduleManager extends ConsumerStatefulWidget {
  final String routineId;
  final String? routineName;

  const WeeklyScheduleManager({
    super.key,
    this.routineId = WeeklyScheduleProfile.defaultPrimaryId,
    this.routineName,
  });

  @override
  ConsumerState<WeeklyScheduleManager> createState() => _WeeklyScheduleManagerState();
}

class _WeeklyScheduleManagerState extends ConsumerState<WeeklyScheduleManager> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _days = const [
    {'name': 'السبت', 'value': 6},
    {'name': 'الأحد', 'value': 7},
    {'name': 'الاثنين', 'value': 1},
    {'name': 'الثلاثاء', 'value': 2},
    {'name': 'الأربعاء', 'value': 3},
    {'name': 'الخميس', 'value': 4},
    {'name': 'الجمعة', 'value': 5},
  ];

  @override
  void initState() {
    super.initState();
    final todayWeekday = DateTime.now().weekday;
    final initialIndex = _days.indexWhere((d) => d['value'] == todayWeekday);
    _tabController = TabController(
      length: _days.length,
      vsync: this,
      initialIndex: initialIndex != -1 ? initialIndex : 0,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _openAddTaskForDay(int weekday) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return TaskAdditionSheet(
          initialDate: DateTime.now(),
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

  String _weekdayLabel(BuildContext context, int weekday) =>
      WeekdayMultiSelector.labelFor(context, weekday);

  /// Copies a single routine task to one or more user-selected weekdays.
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
                          color: isDark ? Colors.white70 : const Color(0xFF334155),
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

  /// Copies all routines from [sourceWeekday] to multiple selected target days.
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
                      style: const TextStyle(fontSize: 13.5),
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
                      isAr ? 'عند وجود مهام في اليوم المستهدف:' : 'If target day has tasks:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                        color: isDark ? Colors.white70 : const Color(0xFF475569),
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
          isAr ? 'تم مسح $removed مهام من يوم $dayName' : 'Cleared $removed tasks from $dayName',
          type: SiyaqToastType.info,
        );
      }
    }
  }

  void _showCopyScheduleDialog(int targetWeekday) {
    int sourceWeekday = _days.firstWhere((d) => d['value'] != targetWeekday)['value'];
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Text(l10n.weeklyCopyDialogTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.weeklyCopyDialogDesc),
                  const SizedBox(height: 12),
                  SolariumGlassDropdown<int>(
                    value: sourceWeekday,
                    items: _days
                        .where((d) => d['value'] != targetWeekday)
                        .map((d) => SolariumDropdownItem<int>(
                              value: d['value'] as int,
                              label: _weekdayLabel(context, d['value'] as int),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          sourceWeekday = val;
                        });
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
                            (t.routineId ?? WeeklyScheduleProfile.defaultPrimaryId) ==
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

                    final nonDuplicate = analysis['nonDuplicateIncoming'] as List<TaskItem>;
                    final existing = analysis['existingTargetTasks'] as List<TaskItem>;
                    final conflicting = analysis['conflictingIncoming'] as List<TaskItem>;

                    if (nonDuplicate.isEmpty) {
                      Navigator.of(dialogCtx).pop();
                      SiyaqToast.show(
                        context,
                        isAr
                            ? 'جميع مهام هذا اليوم متطابقة وموجودة بالفعل ولا توجد مهام جديدة لنسخها'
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

                      if (mode == 'replace') {
                        SiyaqToast.show(context, isAr ? 'تم استبدال الجدول بالكامل واستيراد $count مهام! ✨' : 'Schedule replaced with $count tasks! ✨', type: SiyaqToastType.success);
                      } else if (mode == 'skip_conflicts') {
                        if (count > 0) {
                          SiyaqToast.show(context, isAr ? 'تم استيراد $count مهام غير متعارضة بنجاح! ✨' : 'Imported $count non-conflicting tasks! ✨', type: SiyaqToastType.success);
                        } else {
                          SiyaqToast.show(context, isAr ? 'تم تخطي جميع المهام لتعارضها مع أوقات الجدول الحالي' : 'All tasks skipped due to conflicts', type: SiyaqToastType.warning);
                        }
                      } else {
                        SiyaqToast.show(context, isAr ? 'تم دمج واستيراد $count مهام بنجاح! ✨' : 'Merged $count tasks! ✨', type: SiyaqToastType.success);
                      }
                    } else {
                      final count = await scheduleNotifier.executeCloneTasks(
                        nonDuplicateIncoming: nonDuplicate,
                        existingTargetTasks: existing,
                        targetTaskType: 'weekly_routine',
                        targetWeekday: targetWeekday,
                        targetRoutineId: widget.routineId,
                        mode: 'add_all',
                      );
                      SiyaqToast.show(context, isAr ? 'تم استيراد $count مهام بنجاح! 📌' : 'Imported $count tasks! 📌', type: SiyaqToastType.success);
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(l10n.weeklyImportConfirm),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SiyaqColors.accentGold,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheduleState = ref.watch(scheduleProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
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
              // شريط العنوان المتجاوب
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back_ios_new, size: 20, color: isDark ? Colors.white : const Color(0xFF0F172A)),
                      tooltip: 'رجوع',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          widget.routineName ?? context.l10n.weeklyTitle,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    MediaQuery.of(context).size.width < 450
                        ? IconButton(
                            icon: const Icon(Icons.file_download_outlined, size: 20),
                            tooltip: context.l10n.weeklyImportBtn,
                            style: IconButton.styleFrom(
                              backgroundColor: isDark ? SiyaqColors.accentGold.withOpacity(0.2) : const Color(0xFFFEF3C7),
                              foregroundColor: isDark ? SiyaqColors.accentGold : const Color(0xFF92400E),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.all(8),
                            ),
                            onPressed: () => _showCopyScheduleDialog(_days[_tabController.index]['value']),
                          )
                        : ElevatedButton.icon(
                            onPressed: () => _showCopyScheduleDialog(_days[_tabController.index]['value']),
                            icon: const Icon(Icons.file_download_outlined, size: 18),
                            label: Text(context.l10n.weeklyImportBtn),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark ? SiyaqColors.accentGold.withOpacity(0.2) : const Color(0xFFFEF3C7),
                              foregroundColor: isDark ? SiyaqColors.accentGold : const Color(0xFF92400E),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                          ),
                  ],
                ),
              ),

              // شريط الأيام (Tabs) مع عداد المهام لكل يوم
              TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
                labelColor: isDark ? Colors.white : const Color(0xFF0F172A),
                unselectedLabelColor: isDark ? Colors.white38 : const Color(0xFF64748B),
                tabs: _days.map((day) {
                  final dayVal = day['value'] as int;
                  final count = scheduleState.allTasks
                      .where((t) =>
                          t.taskType == 'weekly_routine' &&
                          (t.routineId ?? WeeklyScheduleProfile.defaultPrimaryId) ==
                              widget.routineId &&
                          t.weekday == dayVal)
                      .length;
                  final label = _weekdayLabel(context, dayVal);
                  return Tab(
                    text: count > 0 ? '$label ($count)' : label,
                  );
                }).toList(),
              ),

              // محتوى التبويبات
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: _days.map((day) {
                    final int weekdayValue = day['value'];
                    // تصفية مهام الروتين الأسبوعي لهذا اليوم المحدد
                    final dayRoutineTasks = scheduleState.allTasks
                        .where((t) =>
                            t.taskType == 'weekly_routine' &&
                            (t.routineId ?? WeeklyScheduleProfile.defaultPrimaryId) ==
                                widget.routineId &&
                            t.weekday == weekdayValue)
                        .toList();

                    // ترتيب المهام حسب وقت البدء
                    dayRoutineTasks.sort((a, b) => a.startTime.compareTo(b.startTime));

                    return _buildDayRoutineList(weekdayValue, dayRoutineTasks, isDark);
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  DateTime _nextDateForWeekday(int weekday) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = (weekday - today.weekday + 7) % 7;
    return today.add(Duration(days: diff));
  }

  List<_TimelineEntry> _buildTimelineEntries({
    required int weekday,
    required List<TaskItem> rawTasks,
    required PrayerTimes? prayers,
    required bool isAr,
  }) {
    final targetDate = _nextDateForWeekday(weekday);
    final mappedTasks = rawTasks.map((t) {
      final start = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        t.startTime.hour,
        t.startTime.minute,
      );
      var end = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        t.endTime.hour,
        t.endTime.minute,
      );
      if (end.isBefore(start)) end = end.add(const Duration(days: 1));
      return t.copyWith(startTime: start, endTime: end);
    }).toList();

    final settings = ref.read(settingsProvider);
    final List<TaskItem> displayTasks = prayers != null
        ? ScheduleAdjuster(prayerConfigs: settings.prayerConfigs)
            .adjustSchedule(mappedTasks, prayers)
        : mappedTasks;

    final rawById = {for (final t in rawTasks) t.id: t};
    final entries = <_TimelineEntry>[
      for (final t in displayTasks)
        _TimelineEntry.task(
          task: rawById[t.originalTaskId ?? t.id] ?? t,
          displayStart: t.startTime,
          displayEnd: t.endTime,
        ),
    ];

    if (prayers != null) {
      final prayerSlots = [
        (isAr ? 'الفجر' : 'Fajr', prayers.fajr),
        (isAr ? 'الظهر' : 'Dhuhr', prayers.dhuhr),
        (isAr ? 'العصر' : 'Asr', prayers.asr),
        (isAr ? 'المغرب' : 'Maghrib', prayers.maghrib),
        (isAr ? 'العشاء' : 'Isha', prayers.isha),
      ];
      for (final (name, time) in prayerSlots) {
        entries.add(_TimelineEntry.prayer(name: name, time: time));
      }
    }

    entries.sort((a, b) => a.sortTime.compareTo(b.sortTime));
    return entries;
  }

  Widget _buildPrayerStrip(String name, DateTime time, bool isDark) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    final accent = isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Expanded(
            child: Divider(
              color: accent.withValues(alpha: 0.25),
              thickness: 1,
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.14 : 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: accent.withValues(alpha: 0.35),
                width: 0.9,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.mosque_rounded, size: 13, color: accent),
                const SizedBox(width: 6),
                Text(
                  '$name · $hh:$mm',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : const Color(0xFF0F766E),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Divider(
              color: accent.withValues(alpha: 0.25),
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayRoutineList(int weekday, List<TaskItem> tasks, bool isDark) {
    final targetDate = _nextDateForWeekday(weekday);
    final prayers = ref.watch(prayerTimesProvider(targetDate)).value;
    final isAr = context.isArabic;

    if (tasks.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.calendar_view_week_rounded,
                size: 56,
                color: isDark ? Colors.white24 : const Color(0xFF94A3B8),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.weeklyEmptyMsg,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.grey : const Color(0xFF64748B),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _openAddTaskForDay(weekday),
                icon: const Icon(Icons.add_rounded),
                label: Text(context.l10n.weeklyAddRoutineBtn),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              if (prayers != null) ...[
                const SizedBox(height: 24),
                _buildPrayerStrip(isAr ? 'الفجر' : 'Fajr', prayers.fajr, isDark),
                _buildPrayerStrip(isAr ? 'الظهر' : 'Dhuhr', prayers.dhuhr, isDark),
                _buildPrayerStrip(isAr ? 'العصر' : 'Asr', prayers.asr, isDark),
                _buildPrayerStrip(isAr ? 'المغرب' : 'Maghrib', prayers.maghrib, isDark),
                _buildPrayerStrip(isAr ? 'العشاء' : 'Isha', prayers.isha, isDark),
              ],
            ],
          ),
        ),
      );
    }

    final timeline = _buildTimelineEntries(
      weekday: weekday,
      rawTasks: tasks,
      prayers: prayers,
      isAr: isAr,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                context.isArabic
                    ? 'المهام الروتينية المجدولة (${tasks.length})'
                    : 'Scheduled Routines (${tasks.length})',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.drive_file_move_rtl_rounded,
                    color: isDark ? SiyaqColors.accentGold : const Color(0xFFB45309),
                    size: 20,
                  ),
                  tooltip: context.isArabic
                      ? 'تعميم هذا اليوم لأيام أخرى'
                      : 'Copy this day to other days',
                  onPressed: () => _showPushDayToOthersDialog(weekday, tasks),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_sweep_outlined,
                    color: Colors.redAccent,
                    size: 20,
                  ),
                  tooltip: context.isArabic
                      ? 'مسح مهام هذا اليوم'
                      : 'Clear this day',
                  onPressed: () => _confirmClearDay(weekday, tasks.length),
                ),
                IconButton(
                  icon: Icon(
                    Icons.add_circle_outline_rounded,
                    color: isDark ? SiyaqColors.accentGold : const Color(0xFFD97706),
                  ),
                  tooltip: context.l10n.weeklyAddRoutineBtn,
                  onPressed: () => _openAddTaskForDay(weekday),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...timeline.map((entry) {
          if (entry.isPrayer) {
            return _buildPrayerStrip(entry.prayerName!, entry.sortTime, isDark);
          }
          final task = entry.task!;
          final dispStart = entry.displayStart!;
          final dispEnd = entry.displayEnd!;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: SolariumGlassContainer(
              padding: const EdgeInsets.all(16),
              borderRadius: 20,
              child: Row(
                children: [
                  // أيقونة الحالة (نوم أو مهمة عادية)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: task.isSleepTime
                          ? (isDark ? Colors.indigoAccent.withOpacity(0.2) : const Color(0xFFEEF2FF))
                          : (isDark ? SiyaqColors.accentGold.withOpacity(0.2) : const Color(0xFFFEF3C7)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      task.isSleepTime ? Icons.bedtime_rounded : Icons.task_alt_rounded,
                      color: task.isSleepTime ? (isDark ? Colors.indigoAccent : const Color(0xFF4338CA)) : (isDark ? SiyaqColors.accentGold : const Color(0xFFB45309)),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 16),

                  // تفاصيل المهمة
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${dispStart.hour.toString().padLeft(2, '0')}:${dispStart.minute.toString().padLeft(2, '0')} - ${dispEnd.hour.toString().padLeft(2, '0')}:${dispEnd.minute.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            color: isDark ? Colors.white60 : const Color(0xFF64748B),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // أزرار التحكم
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.copy_all_rounded,
                          color: isDark ? Colors.lightBlueAccent : const Color(0xFF0284C7),
                          size: 20,
                        ),
                        tooltip: context.isArabic
                            ? 'نسخ المهمة لأيام أخرى'
                            : 'Copy task to other days',
                        onPressed: () => _showCopySingleTaskDialog(task, weekday),
                      ),
                      IconButton(
                        icon: Icon(Icons.edit_outlined, color: isDark ? SiyaqColors.accentGold : const Color(0xFFD97706), size: 20),
                        tooltip: context.isArabic ? 'تعديل المهمة الروتينية' : 'Edit routine',
                        onPressed: () => _editTaskForDay(task, weekday),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                        tooltip: context.isArabic ? 'حذف المهمة' : 'Delete task',
                        onPressed: () {
                          ref.read(scheduleProvider.notifier).deleteTask(task.id);
                          SiyaqToast.show(
                            context,
                            context.isArabic
                                ? 'تمت إزالة المهمة الروتينية'
                                : 'Routine task removed',
                            type: SiyaqToastType.info,
                          );
                        },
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
}

class _TimelineEntry {
  final bool isPrayer;
  final String? prayerName;
  final DateTime sortTime;
  final TaskItem? task;
  final DateTime? displayStart;
  final DateTime? displayEnd;

  const _TimelineEntry._({
    required this.isPrayer,
    this.prayerName,
    required this.sortTime,
    this.task,
    this.displayStart,
    this.displayEnd,
  });

  factory _TimelineEntry.prayer({
    required String name,
    required DateTime time,
  }) =>
      _TimelineEntry._(isPrayer: true, prayerName: name, sortTime: time);

  factory _TimelineEntry.task({
    required TaskItem task,
    required DateTime displayStart,
    required DateTime displayEnd,
  }) =>
      _TimelineEntry._(
        isPrayer: false,
        sortTime: displayStart,
        task: task,
        displayStart: displayStart,
        displayEnd: displayEnd,
      );
}
