import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/task_item.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/solarium_glass_dropdown.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/weekday_multi_selector.dart';
import '../../tours/tour_models.dart';
import '../providers/schedule_provider.dart';

class TaskAdditionSheet extends ConsumerStatefulWidget {
  final DateTime initialDate;
  final TimeOfDay? initialStartTime;
  final TimeOfDay? initialEndTime;
  final String allowedTaskType; // 'single_date', 'weekly_routine', 'ramadan', 'special_day'
  final int? fixedWeekday; // 1 (Mon) - 7 (Sun)
  final TaskItem? taskToEdit;
  final bool isFromCalendar;
  final bool scrollToPrayerReaction;
  final bool allowMultiWeekdaySelection;
  final String? routineId;
  final String? specialDayId;

  const TaskAdditionSheet({
    super.key,
    required this.initialDate,
    this.initialStartTime,
    this.initialEndTime,
    this.allowedTaskType = 'single_date',
    this.fixedWeekday,
    this.taskToEdit,
    this.isFromCalendar = false,
    this.scrollToPrayerReaction = false,
    this.allowMultiWeekdaySelection = false,
    this.routineId,
    this.specialDayId,
  });

  @override
  ConsumerState<TaskAdditionSheet> createState() => _TaskAdditionSheetState();
}

class _TaskAdditionSheetState extends ConsumerState<TaskAdditionSheet> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _scrollController = ScrollController();
  
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  
  late String _taskType;
  late int _weekday; // 1 (Mon) - 7 (Sun)
  late Set<int> _selectedWeekdays;
  bool _isSleepTime = false;
  String _prayerReaction = 'shift'; // 'shift', 'shift_before', 'pause', 'cancel', 'none'
  int _priority = 2; // 1 = low, 2 = medium, 3 = high
  bool _applyToWeeklyRoutine = false;

  @override
  void initState() {
    super.initState();
    if (widget.taskToEdit != null) {
      final t = widget.taskToEdit!;
      // تنظيف العنوان من شارات التكملة
      _titleController.text = t.title.replaceAll(RegExp(r'\s*\((تكملة من أمس|تكملة من روتين أمس|جزء \d+)\)'), '');
      _descController.text = t.description;
      _startTime = TimeOfDay(hour: t.startTime.hour, minute: t.startTime.minute);
      _endTime = TimeOfDay(hour: t.endTime.hour, minute: t.endTime.minute);
      _taskType = t.taskType;
      _weekday = t.weekday ?? widget.initialDate.weekday;
      _isSleepTime = t.isSleepTime;
      _prayerReaction = t.prayerReaction;
      _priority = t.priority;
      _applyToWeeklyRoutine = widget.allowedTaskType == 'weekly_routine';
    } else {
      _startTime = widget.initialStartTime ?? const TimeOfDay(hour: 9, minute: 0);
      _endTime = widget.initialEndTime ?? const TimeOfDay(hour: 10, minute: 0);
      _taskType = widget.allowedTaskType;
      _weekday = widget.fixedWeekday ?? widget.initialDate.weekday;
    }
    _selectedWeekdays = {_weekday};

    if (widget.scrollToPrayerReaction) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!_jumpToPrayerReactionTarget()) {
          Future<void>.delayed(const Duration(milliseconds: 60), () {
            if (mounted) _jumpToPrayerReactionTarget();
          });
        }
      });
    }
  }

  /// Jumps directly to the prayer adaptation block for tour previews.
  bool _jumpToPrayerReactionTarget() {
    if (!_scrollController.hasClients ||
        !_scrollController.position.hasContentDimensions) {
      return false;
    }
    final targetCtx =
        TourTargetRegistry.keyFor(TourTargetId.taskSheetPrayerReaction)
            .currentContext;
    final ro = targetCtx?.findRenderObject();
    if (ro != null && ro.attached) {
      final vp = RenderAbstractViewport.of(ro);
      final reveal = vp
          .getOffsetToReveal(ro, 0.12)
          .offset
          .clamp(
            _scrollController.position.minScrollExtent,
            _scrollController.position.maxScrollExtent,
          )
          .toDouble();
      _scrollController.jumpTo(reveal);
      return true;
    }
    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    return true;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // تنسيق الوقت بنظام 12 ساعة حسب اللغة
  String _format12Hour(BuildContext context, TimeOfDay time) {
    final l10n = context.l10n;
    final isAr = context.isArabic;
    final hour = time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = isAr ? (hour < 12 ? 'ص' : 'م') : (hour < 12 ? 'AM' : 'PM');
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    assert(l10n.appTitle.isNotEmpty);
    return '$displayHour:$minute $period';
  }

  // فتح نافذة اختيار الوقت بنظام 12 ساعة
  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    final initial = isStart ? _startTime : _endTime;

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: isStart ? l10n.taskSheetStartTime : l10n.taskSheetEndTime,
      confirmText: context.isArabic ? 'موافق' : 'OK',
      cancelText: l10n.cancelAction,
      builder: (context, child) {
        return Theme(
          data: isDark
              ? ThemeData.dark().copyWith(
                  colorScheme: const ColorScheme.dark(
                    primary: SiyaqColors.accentGold,
                    onPrimary: Colors.black,
                    surface: Color(0xFF0F172A),
                    onSurface: Colors.white,
                  ),
                  timePickerTheme: TimePickerThemeData(
                    backgroundColor: const Color(0xFF0F172A),
                    hourMinuteColor: const Color(0xFF1E293B),
                    hourMinuteTextColor: Colors.white,
                    dialBackgroundColor: const Color(0xFF1E293B),
                    dialHandColor: SiyaqColors.accentGold,
                    dialTextColor: Colors.white,
                    dayPeriodColor: const Color(0xFF1E293B),
                    dayPeriodTextColor: Colors.white,
                    helpTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                )
              : ThemeData.light().copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: SiyaqColors.accentGoldDark,
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: Color(0xFF0F172A),
                  ),
                  timePickerTheme: TimePickerThemeData(
                    backgroundColor: Colors.white,
                    hourMinuteColor: const Color(0xFFF1F5F9),
                    hourMinuteTextColor: const Color(0xFF0F172A),
                    dialBackgroundColor: const Color(0xFFF8FAFC),
                    dialHandColor: SiyaqColors.accentGold,
                    dialTextColor: const Color(0xFF0F172A),
                    dayPeriodColor: const Color(0xFFF1F5F9),
                    dayPeriodTextColor: const Color(0xFF0F172A),
                    helpTextStyle: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  void _extendDurationBy(int minutesToAdd) {
    setState(() {
      final currentEndMinutes = _endTime.hour * 60 + _endTime.minute;
      final newEndMinutes = (currentEndMinutes + minutesToAdd) % (24 * 60);
      _endTime = TimeOfDay(hour: newEndMinutes ~/ 60, minute: newEndMinutes % 60);
    });
  }

  String _getCalculatedDurationString(BuildContext context) {
    final startMin = _startTime.hour * 60 + _startTime.minute;
    var endMin = _endTime.hour * 60 + _endTime.minute;
    if (endMin <= startMin) {
      endMin += 24 * 60; // دعم عبور منتصف الليل بسلاسة
    }
    final diff = endMin - startMin;
    final hours = diff ~/ 60;
    final mins = diff % 60;
    final isAr = context.isArabic;

    if (hours > 0 && mins > 0) {
      return isAr ? '$hours س و $mins د' : '${hours}h ${mins}m';
    } else if (hours > 0) {
      return isAr ? '$hours س' : '${hours}h';
    } else {
      return isAr ? '$mins د' : '${mins}m';
    }
  }

  Future<void> _saveTask() async {
    final l10n = context.l10n;
    if (_titleController.text.isEmpty) {
      SiyaqToast.show(
        context,
        l10n.taskTitleRequiredToast,
        type: SiyaqToastType.warning,
      );
      return;
    }

    if (_startTime.hour == _endTime.hour && _startTime.minute == _endTime.minute) {
      SiyaqToast.show(
        context,
        l10n.taskZeroDurationToast,
        type: SiyaqToastType.warning,
      );
      return;
    }

    final startDateTime = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
      _startTime.hour,
      _startTime.minute,
    );

    var endDateTime = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
      _endTime.hour,
      _endTime.minute,
    );

    // دعم المهام وأوقات النوم التي تعبر منتصف الليل (مثل من 10:00 مساءً حتى 3:30 صباحاً)
    if (endDateTime.isBefore(startDateTime)) {
      endDateTime = endDateTime.add(const Duration(days: 1));
    }

    final scheduleNotifier = ref.read(scheduleProvider.notifier);

    // حالة 1: تعديل مهمة موجودة مسبقاً (مع خيار تطبيق التعديل على الروتين أو اليوم فقط)
    if (widget.taskToEdit != null) {
      final updatedTask = widget.taskToEdit!.copyWith(
        title: _titleController.text,
        description: _descController.text,
        startTime: startDateTime,
        endTime: endDateTime,
        isSleepTime: _isSleepTime,
        prayerReaction: _prayerReaction,
        isFlexible: !_isSleepTime,
        priority: _priority,
      );

      if (widget.specialDayId != null ||
          widget.taskToEdit!.taskType == 'special_day') {
        await scheduleNotifier.updateTask(
          updatedTask.copyWith(
            templateId: widget.specialDayId ?? widget.taskToEdit!.templateId,
          ),
        );
      } else {
        await scheduleNotifier.updateTaskForDate(
          originalTask: widget.taskToEdit!,
          updatedTask: updatedTask,
          date: widget.initialDate,
          applyToWeeklyRoutine: _applyToWeeklyRoutine,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
        SiyaqToast.show(
          context,
          _applyToWeeklyRoutine
              ? l10n.taskUpdatedWeeklyToast
              : l10n.taskUpdatedSingleToast,
          type: SiyaqToastType.success,
        );
      }
      return;
    }

    // حالة 3: إضافة مهمة جديدة لأول مرة
    if (widget.allowMultiWeekdaySelection &&
        (_taskType == 'weekly_routine' || _taskType == 'ramadan') &&
        _selectedWeekdays.isNotEmpty) {
      final orderedDays = WeekdayMultiSelector.orderedWeekdays
          .where(_selectedWeekdays.contains)
          .toList();
      final batch = orderedDays
          .map(
            (day) => TaskItem(
              id: const Uuid().v4(),
              title: _titleController.text,
              description: _descController.text,
              startTime: startDateTime,
              endTime: endDateTime,
              taskType: _taskType,
              weekday: day,
              routineId: _taskType == 'weekly_routine' ? widget.routineId : null,
              isSleepTime: _isSleepTime,
              prayerReaction: _prayerReaction,
              isFlexible: !_isSleepTime,
              priority: _priority,
            ),
          )
          .toList();

      await scheduleNotifier.addTasksBatch(batch);
      if (mounted) {
        Navigator.of(context).pop();
        SiyaqToast.show(
          context,
          batch.length > 1
              ? (context.isArabic
                  ? 'تمت إضافة المهمة لـ ${batch.length} أيام بنجاح! ✨'
                  : 'Added routine to ${batch.length} days! ✨')
              : l10n.taskAddedToast,
          type: SiyaqToastType.success,
        );
      }
      return;
    }

    final newTask = TaskItem(
      id: const Uuid().v4(),
      title: _titleController.text,
      description: _descController.text,
      startTime: startDateTime,
      endTime: endDateTime,
      taskType: _taskType,
      weekday: _taskType == 'weekly_routine' || _taskType == 'ramadan' ? _weekday : null,
      templateId: _taskType == 'special_day' ? widget.specialDayId : null,
      routineId: _taskType == 'weekly_routine' ? widget.routineId : null,
      isSleepTime: _isSleepTime,
      prayerReaction: _prayerReaction,
      isFlexible: !_isSleepTime,
      priority: _priority,
    );

    if (_taskType == 'single_date' ||
        (_taskType == 'special_day' && widget.specialDayId == null)) {
      final conflicts = scheduleNotifier.checkOverlappingTasks(newTask);
      if (conflicts.isNotEmpty) {
        _showConflictDialog(newTask, conflicts);
        return;
      }
    }

    scheduleNotifier.addTask(newTask);
    Navigator.of(context).pop();
    
    SiyaqToast.show(
      context,
      l10n.taskAddedToast,
      type: SiyaqToastType.success,
    );
  }

  void _showConflictDialog(TaskItem newTask, List<TaskItem> conflicts) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final l10n = ctx.l10n;
        final isAr = ctx.isArabic;
        return Dialog(
          backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 28),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.taskConflictTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  isAr
                      ? 'المهمة الجديدة تتقاطع مع ${conflicts.length} مهمة في جدولك:\n'
                          '${conflicts.map((c) => "• ${c.title}").join("\n")}\n\n'
                          'ماذا تريد أن تفعل؟'
                      : 'This task overlaps with ${conflicts.length} existing task(s):\n'
                          '${conflicts.map((c) => "• ${c.title}").join("\n")}\n\n'
                          'How would you like to handle this?',
                  style: TextStyle(
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    ref.read(scheduleProvider.notifier).resolveConflictingTasks(newTask, conflicts, 'trim');
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.cut_rounded, size: 18),
                  label: Text(l10n.taskConflictTrim),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SiyaqColors.accentGold,
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    ref.read(scheduleProvider.notifier).resolveConflictingTasks(newTask, conflicts, 'delete');
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(l10n.taskConflictDelete),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    l10n.taskConflictCancel,
                    style: TextStyle(color: isDark ? Colors.white60 : const Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFA0E1524) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32.0)),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.18) : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.5) : const Color(0x200F172A),
            blurRadius: 36,
            spreadRadius: 4,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24.0),
      child: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.taskToEdit != null
                        ? context.l10n.taskSheetEditTitle
                        : context.l10n.taskSheetAddTitle,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18, 
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: isDark ? Colors.white70 : const Color(0xFF475569)),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildTaskTypeContextBadge(context, isDark),
            const SizedBox(height: 16),

            if (widget.allowMultiWeekdaySelection &&
                widget.taskToEdit == null &&
                (_taskType == 'weekly_routine' || _taskType == 'ramadan')) ...[
              Text(
                context.isArabic
                    ? 'الأيام المختارة (${_selectedWeekdays.length})'
                    : 'Repeat on Days (${_selectedWeekdays.length})',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              WeekdayMultiSelector(
                selectedWeekdays: _selectedWeekdays,
                requireAtLeastOne: true,
                onChanged: (next) {
                  setState(() {
                    _selectedWeekdays = next;
                    if (next.isNotEmpty) {
                      _weekday = next.first;
                    }
                  });
                },
              ),
              const SizedBox(height: 14),
            ] else if ((_taskType == 'weekly_routine' || _taskType == 'ramadan') && widget.fixedWeekday == null) ...[
              Text(
                context.l10n.taskSheetRepeatDay,
                style: TextStyle(
                  fontWeight: FontWeight.bold, 
                  fontSize: 13,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              SolariumGlassDropdown<int>(
                value: _weekday,
                items: [
                  SolariumDropdownItem(value: 1, label: context.l10n.dayMonday),
                  SolariumDropdownItem(value: 2, label: context.l10n.dayTuesday),
                  SolariumDropdownItem(value: 3, label: context.l10n.dayWednesday),
                  SolariumDropdownItem(value: 4, label: context.l10n.dayThursday),
                  SolariumDropdownItem(value: 5, label: context.l10n.dayFriday),
                  SolariumDropdownItem(value: 6, label: context.l10n.daySaturday),
                  SolariumDropdownItem(value: 7, label: context.l10n.daySunday),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _weekday = val;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
            ],

            TextField(
              controller: _titleController,
              style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
              decoration: InputDecoration(
                labelText: context.l10n.taskSheetTitleLabel,
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _descController,
              style: TextStyle(color: isDark ? Colors.white : const Color(0xFF0F172A)),
              decoration: InputDecoration(
                labelText: context.l10n.taskSheetDescLabel,
              ),
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    context.l10n.taskSheetTimingTitle,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold, 
                      fontSize: 13,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? SiyaqColors.accentGold.withOpacity(0.18) : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? SiyaqColors.accentGold.withOpacity(0.35) : const Color(0xFFFCD34D),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined, 
                        size: 14, 
                        color: isDark ? SiyaqColors.accentGold : const Color(0xFFB45309),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.l10n.taskSheetDuration(_getCalculatedDurationString(context)),
                        style: TextStyle(
                          fontSize: 12, 
                          fontWeight: FontWeight.bold, 
                          color: isDark ? SiyaqColors.accentGold : const Color(0xFF92400E),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _selectTime(context, true),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? SiyaqColors.accentGold.withOpacity(0.45) : const Color(0xFFE2E8F0), 
                          width: 1.3,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.taskSheetStartTime,
                            style: TextStyle(
                              fontSize: 11, 
                              color: isDark ? Colors.white60 : const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _format12Hour(context, _startTime),
                                style: TextStyle(
                                  fontSize: 15, 
                                  fontWeight: FontWeight.bold, 
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                              const Icon(Icons.access_time_filled_rounded, size: 18, color: SiyaqColors.accentGold),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _selectTime(context, false),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark ? const Color(0xFF0EA5E9).withOpacity(0.45) : const Color(0xFFE2E8F0), 
                          width: 1.3,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.taskSheetEndTime,
                            style: TextStyle(
                              fontSize: 11, 
                              color: isDark ? Colors.white60 : const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _format12Hour(context, _endTime),
                                style: TextStyle(
                                  fontSize: 15, 
                                  fontWeight: FontWeight.bold, 
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                              const Icon(Icons.access_time_filled_rounded, size: 18, color: Color(0xFF0EA5E9)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _buildQuickDurationChip(context.isArabic ? '+15 د' : '+15m', 15, isDark),
                _buildQuickDurationChip(context.isArabic ? '+30 د' : '+30m', 30, isDark),
                _buildQuickDurationChip(context.isArabic ? '+45 د' : '+45m', 45, isDark),
                _buildQuickDurationChip(context.isArabic ? '+1 ساعة' : '+1h', 60, isDark),
                _buildQuickDurationChip(context.isArabic ? '+1.5 س' : '+1.5h', 90, isDark),
                _buildQuickDurationChip(context.isArabic ? '+2 ساعة' : '+2h', 120, isDark),
              ],
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B).withOpacity(0.5) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  context.l10n.taskSheetSleepTitle,
                  style: TextStyle(
                    fontSize: 14, 
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                subtitle: Text(
                  context.l10n.taskSheetSleepSubtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
                value: _isSleepTime,
                activeColor: Colors.indigoAccent,
                onChanged: (val) {
                  setState(() {
                    _isSleepTime = val;
                  });
                },
              ),
            ),

            if (_isSleepTime) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.l10n.taskSheetSleepWarning,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),
            TourTarget(
              id: TourTargetId.taskSheetPrayerReaction,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.03)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withOpacity(0.08)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.taskSheetPrayerReactionTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildPrayerReactionCard('shift', context.l10n.reactionShiftTitle, context.l10n.reactionShiftSubtitle, isDark),
                    const SizedBox(height: 6),
                    _buildPrayerReactionCard('shift_before', context.l10n.reactionShiftBeforeTitle, context.l10n.reactionShiftBeforeSubtitle, isDark),
                    const SizedBox(height: 6),
                    _buildPrayerReactionCard('pause', context.l10n.reactionPauseTitle, context.l10n.reactionPauseSubtitle, isDark),
                    const SizedBox(height: 6),
                    _buildPrayerReactionCard('cancel', context.l10n.reactionCancelTitle, context.l10n.reactionCancelSubtitle, isDark),
                    const SizedBox(height: 6),
                    _buildPrayerReactionCard('none', context.l10n.reactionNoneTitle, context.l10n.reactionNoneSubtitle, isDark),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            if (widget.taskToEdit != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: _applyToWeeklyRoutine 
                      ? (isDark ? SiyaqColors.accentGold.withOpacity(0.15) : const Color(0xFFFEF3C7))
                      : (isDark ? const Color(0xFF1E293B).withOpacity(0.5) : const Color(0xFFF8FAFC)),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _applyToWeeklyRoutine 
                        ? (isDark ? SiyaqColors.accentGold.withOpacity(0.5) : const Color(0xFFF59E0B))
                        : (isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
                  ),
                ),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: SiyaqColors.accentGold,
                  title: Text(
                    context.l10n.taskSheetApplyWeeklyTitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  subtitle: Text(
                    _applyToWeeklyRoutine
                        ? context.l10n.taskSheetApplyWeeklyOn
                        : context.l10n.taskSheetApplyWeeklyOff,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? SiyaqColors.darkTextSecondary : const Color(0xFF64748B),
                    ),
                  ),
                  value: _applyToWeeklyRoutine,
                  onChanged: (val) {
                    setState(() {
                      _applyToWeeklyRoutine = val;
                    });
                  },
                ),
              ),
            ],

            ElevatedButton(
              onPressed: () => _saveTask(),
              style: ElevatedButton.styleFrom(
                backgroundColor: SiyaqColors.accentGold,
                foregroundColor: Colors.black87,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                widget.taskToEdit != null ? context.l10n.taskSheetSaveEdits : context.l10n.taskSheetSaveNew,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskTypeContextBadge(BuildContext context, bool isDark) {
    final l10n = context.l10n;
    final localeTag = context.isArabic ? 'ar' : 'en';
    IconData icon;
    String title;
    String subtitle;
    Color accentColor = SiyaqColors.accentGold;

    switch (_taskType) {
      case 'weekly_routine':
        icon = Icons.calendar_view_week_rounded;
        title = l10n.settingsWeeklyTitle;
        subtitle = context.isArabic
            ? '📌 يتكرر تلقائياً كل أسبوع في يوم ${_getWeekdayName(context, _weekday)}'
            : '📌 Repeats every week on ${_getWeekdayName(context, _weekday)}';
        break;
      case 'ramadan':
        icon = Icons.nightlight_round;
        title = l10n.ramadanTitle;
        subtitle = context.isArabic
            ? '🌙 يتكرر في رمضان كل يوم ${_getWeekdayName(context, _weekday)}'
            : '🌙 Repeats in Ramadan on ${_getWeekdayName(context, _weekday)}';
        break;
      case 'special_day':
        icon = Icons.auto_awesome_rounded;
        title = l10n.settingsTemplatesTitle;
        subtitle = '⭐ ${DateFormat('yyyy/MM/dd', localeTag).format(widget.initialDate)}';
        break;
      case 'single_date':
      default:
        icon = Icons.today_rounded;
        title = context.isArabic ? 'مهمة مؤقتة (لتاريخ محدد)' : 'Single-Day Task';
        subtitle = '📅 ${DateFormat('EEEE, d MMMM yyyy', localeTag).format(widget.initialDate)}';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? accentColor.withOpacity(0.35) : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: isDark ? accentColor : const Color(0xFFB45309), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickDurationChip(String label, int minutes, bool isDark) {
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white70 : const Color(0xFF334155),
        ),
      ),
      backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
        ),
      ),
      onPressed: () => _extendDurationBy(minutes),
    );
  }

  Widget _buildPrayerReactionCard(String key, String title, String subtitle, bool isDark) {
    final isSelected = _prayerReaction == key;

    return InkWell(
      onTap: () {
        setState(() {
          _prayerReaction = key;
        });
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? SiyaqColors.accentGold.withOpacity(0.18) : const Color(0xFFFFFBEB))
              : (isDark ? const Color(0xFF1E293B).withOpacity(0.4) : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? (isDark ? SiyaqColors.accentGold : const Color(0xFFD97706))
                : (isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: isDark ? SiyaqColors.accentGold.withOpacity(0.12) : const Color(0x1ADB7706),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: isSelected 
                  ? (isDark ? SiyaqColors.accentGold : const Color(0xFFD97706)) 
                  : (isDark ? Colors.white24 : const Color(0xFF94A3B8)),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isSelected
                          ? (isDark ? Colors.white : const Color(0xFF92400E))
                          : (isDark ? Colors.white70 : const Color(0xFF1E293B)),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected
                          ? (isDark ? Colors.white70 : const Color(0xFF78350F))
                          : (isDark ? Colors.white38 : const Color(0xFF64748B)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getWeekdayName(BuildContext context, int weekday) {
    final l10n = context.l10n;
    switch (weekday) {
      case 1:
        return l10n.dayMonday;
      case 2:
        return l10n.dayTuesday;
      case 3:
        return l10n.dayWednesday;
      case 4:
        return l10n.dayThursday;
      case 5:
        return l10n.dayFriday;
      case 6:
        return l10n.daySaturday;
      case 7:
        return l10n.daySunday;
      default:
        return '';
    }
  }
}
