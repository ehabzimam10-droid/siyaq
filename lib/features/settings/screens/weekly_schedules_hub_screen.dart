import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/weekly_schedule_profile.dart';
import '../../../core/services/hijri_calendar_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import 'weekly_schedule_manager.dart';

/// Hub for managing multiple weekly routine schedules, date-range auto-activation,
/// Primary assignment, manual override, and priority ordering.
class WeeklySchedulesHubScreen extends ConsumerStatefulWidget {
  const WeeklySchedulesHubScreen({super.key});

  @override
  ConsumerState<WeeklySchedulesHubScreen> createState() =>
      _WeeklySchedulesHubScreenState();
}

class _WeeklySchedulesHubScreenState
    extends ConsumerState<WeeklySchedulesHubScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime d) {
    final settings = ref.read(settingsProvider);
    return HijriCalendarService.formatShortNumericOrHijri(
      d,
      calendarType: settings.calendarType,
      isArabic: context.isArabic,
      hijriOffsetDays: settings.hijriOffsetDays,
      hijriAutoAdjust: settings.hijriAutoAdjust,
    );
  }

  Future<void> _openCreateOrEditDialog({WeeklyScheduleProfile? existing}) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    DateTime? startDate = existing?.startDate;
    DateTime? endDate = existing?.endDate;
    bool useDateRange = existing?.hasDateRange ?? false;
    bool makePrimary = existing?.isPrimary ?? false;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final accent =
                isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

            Future<void> pickStart() async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: ctx,
                initialDate: startDate ?? now,
                firstDate: DateTime(now.year - 1),
                lastDate: DateTime(now.year + 5),
              );
              if (picked != null) {
                setDialogState(() {
                  startDate = picked;
                  if (endDate == null || endDate!.isBefore(picked)) {
                    endDate = picked.add(const Duration(days: 29));
                  }
                });
              }
            }

            Future<void> pickEnd() async {
              final base = startDate ?? DateTime.now();
              final picked = await showDatePicker(
                context: ctx,
                initialDate: endDate != null && !endDate!.isBefore(base)
                    ? endDate!
                    : base,
                firstDate: base,
                lastDate: DateTime(base.year + 5),
              );
              if (picked != null) {
                setDialogState(() => endDate = picked);
              }
            }

            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                existing == null
                    ? (isAr ? 'جدول أسبوعي جديد' : 'New Weekly Schedule')
                    : (isAr ? 'تعديل الجدول' : 'Edit Schedule'),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      decoration: InputDecoration(
                        labelText: isAr ? 'اسم الجدول' : 'Schedule Name',
                        hintText: isAr
                            ? 'مثال: جدول الاختبارات أو رمضان'
                            : 'e.g. Exams or Ramadan',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: makePrimary,
                      activeTrackColor: accent,
                      title: Text(
                        isAr ? 'تعيين كجدول رئيسي' : 'Set as Primary Schedule',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      subtitle: Text(
                        isAr
                            ? 'يعمل دائماً عند عدم وجود جدول بتاريخ مخصص (ويُعلّق تاريخه إن وجد)'
                            : 'Active whenever no dated schedule applies (suspends its date range)',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark ? Colors.white60 : const Color(0xFF64748B),
                        ),
                      ),
                      onChanged: (v) => setDialogState(() => makePrimary = v),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: useDateRange,
                      activeTrackColor: accent,
                      title: Text(
                        isAr
                            ? 'تفعيل تلقائي بفترة تاريخية'
                            : 'Auto-activate by date range',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      onChanged: (v) {
                        setDialogState(() {
                          useDateRange = v;
                          if (v && startDate == null) {
                            startDate = DateTime.now();
                            endDate = startDate!.add(const Duration(days: 29));
                          }
                        });
                      },
                    ),
                    if (useDateRange) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: pickStart,
                              icon: const Icon(Icons.date_range_rounded, size: 16),
                              label: Text(
                                startDate != null
                                    ? _fmtDate(startDate!)
                                    : (isAr ? 'من تاريخ' : 'Start'),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: pickEnd,
                              icon: const Icon(Icons.event_rounded, size: 16),
                              label: Text(
                                endDate != null
                                    ? _fmtDate(endDate!)
                                    : (isAr ? 'إلى تاريخ' : 'End'),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (makePrimary)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            isAr
                                ? 'ملاحظة: التاريخ محفوظ وسيعود للعمل تلقائياً إذا اخترت جدولاً رئيسياً آخر.'
                                : 'Note: Date range is saved and resumes if another schedule becomes Primary.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: accent,
                            ),
                          ),
                        ),
                    ],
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
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    final cleanName = nameCtrl.text.trim();
                    if (cleanName.isEmpty) {
                      SiyaqToast.show(
                        context,
                        isAr ? 'اكتب اسم الجدول أولاً' : 'Please enter a name',
                        type: SiyaqToastType.warning,
                      );
                      return;
                    }

                    final notifier = ref.read(scheduleProvider.notifier);
                    final effectiveStart = useDateRange ? startDate : null;
                    final effectiveEnd = useDateRange ? endDate : null;

                    if (effectiveStart != null && effectiveEnd != null) {
                      final overlaps = notifier.findOverlappingProfiles(
                        effectiveStart,
                        effectiveEnd,
                        excludeId: existing?.id,
                      );
                      if (overlaps.isNotEmpty) {
                        final proceed = await _confirmOverlapWarning(overlaps);
                        if (proceed != true) return;
                      }
                    }

                    if (existing == null) {
                      await notifier.addWeeklyProfile(
                        name: cleanName,
                        startDate: effectiveStart,
                        endDate: effectiveEnd,
                        makePrimary: makePrimary,
                      );
                    } else {
                      await notifier.updateWeeklyProfile(
                        existing.copyWith(
                          name: cleanName,
                          startDate: effectiveStart,
                          endDate: effectiveEnd,
                          clearDateRange: !useDateRange,
                          isPrimary: makePrimary,
                        ),
                      );
                    }

                    if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                  },
                  child: Text(isAr ? 'حفظ' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<bool?> _confirmOverlapWarning(
    List<WeeklyScheduleProfile> overlaps,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final names = overlaps.map((o) => '• ${o.name}').join('\n');

    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          isAr ? 'تنبيه تداخل تواريخ' : 'Date Range Overlap',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        content: Text(
          isAr
              ? 'الفترة المختارة تتداخل مع:\n$names\n\nيمكنك الحفظ رغم ذلك وترتيب أولوية الجداول بسحبها للأعلى أو الأسفل.'
              : 'Selected dates overlap with:\n$names\n\nYou can save anyway and drag schedules to set priority.',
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
            style: ElevatedButton.styleFrom(
              backgroundColor: SiyaqColors.accentGold,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'حفظ رغم التداخل' : 'Save Anyway'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteProfile(WeeklyScheduleProfile profile) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          isAr ? 'حذف "${profile.name}"؟' : 'Delete "${profile.name}"?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        content: Text(
          isAr
              ? 'سيتم حذف هذا الجدول وجميع مهامه الروتينية المرتبطة به.'
              : 'This schedule and its routine tasks will be permanently deleted.',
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
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'حذف' : 'Delete'),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      await ref.read(scheduleProvider.notifier).deleteWeeklyProfile(profile.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final scheduleState = ref.watch(scheduleProvider);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(scheduleProvider.notifier);

    final todayActive = notifier.resolveActiveRoutineForDate(
      DateTime.now(),
      manualOverrideId: settings.manualActiveRoutineId,
    );
    final isManualMode = settings.manualActiveRoutineId != null &&
        scheduleState.weeklyProfiles
            .any((p) => p.id == settings.manualActiveRoutineId);
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    return FluidBackground(
      isDark: isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: FloatingAppBar(
          scrollController: _scrollController,
          showBackButton: true,
          title: Text(
            isAr ? 'الجداول الأسبوعية' : 'Weekly Schedules',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openCreateOrEditDialog(),
          backgroundColor: accent,
          foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: Text(isAr ? 'جدول جديد' : 'New Schedule'),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SolariumGlassContainer(
                      padding: const EdgeInsets.all(14),
                      borderRadius: 20,
                      child: Row(
                        children: [
                          Icon(
                            isManualMode
                                ? Icons.push_pin_rounded
                                : Icons.auto_awesome_rounded,
                            color: accent,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  todayActive != null
                                      ? (isAr
                                          ? 'النشط الآن: ${todayActive.name}'
                                          : 'Active now: ${todayActive.name}')
                                      : (isAr
                                          ? 'لا يوجد جدول أسبوعي نشط اليوم'
                                          : 'No active weekly schedule today'),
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
                                  isManualMode
                                      ? (isAr
                                          ? 'مفعّل يدوياً — اسحب الجداول لترتيب الأولوية'
                                          : 'Manual override — drag cards to reorder priority')
                                      : (isAr
                                          ? 'الوضع التلقائي حسب التواريخ والأولوية (الأعلى أولاً)'
                                          : 'Auto mode by date range & priority (top wins)'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark
                                        ? Colors.white60
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isManualMode)
                            TextButton(
                              onPressed: () => ref
                                  .read(settingsProvider.notifier)
                                  .setManualActiveRoutineId(null),
                              child: Text(isAr ? 'الوضع التلقائي' : 'Auto'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ReorderableListView.builder(
                      scrollController: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: scheduleState.weeklyProfiles.length,
                      onReorder: (oldIndex, newIndex) =>
                          notifier.reorderWeeklyProfiles(oldIndex, newIndex),
                      itemBuilder: (ctx, index) {
                        final profile = scheduleState.weeklyProfiles[index];
                        final isManualThis =
                            settings.manualActiveRoutineId == profile.id;
                        final isEffectiveToday = todayActive?.id == profile.id;
                        final taskCount = scheduleState.allTasks
                            .where((t) =>
                                t.taskType == 'weekly_routine' &&
                                (t.routineId ??
                                        WeeklyScheduleProfile.defaultPrimaryId) ==
                                    profile.id)
                            .length;

                        return Padding(
                          key: ValueKey(profile.id),
                          padding: const EdgeInsets.only(bottom: 12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => WeeklyScheduleManager(
                                    routineId: profile.id,
                                    routineName: profile.name,
                                  ),
                                ),
                              );
                            },
                            child: SolariumGlassContainer(
                              padding: const EdgeInsets.all(14),
                              borderRadius: 22,
                              customBorderColor: isEffectiveToday
                                  ? accent.withValues(alpha: 0.7)
                                  : null,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ReorderableDragStartListener(
                                        index: index,
                                        child: Padding(
                                          padding: const EdgeInsetsDirectional.only(
                                            end: 8,
                                          ),
                                          child: Icon(
                                            Icons.drag_indicator_rounded,
                                            color: isDark
                                                ? Colors.white38
                                                : const Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          profile.name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15.5,
                                            color: isDark
                                                ? Colors.white
                                                : const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        isAr ? '$taskCount مهمة' : '$taskCount tasks',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? Colors.white60
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        color: isDark
                                            ? const Color(0xFF1E293B)
                                            : Colors.white,
                                        onSelected: (act) {
                                          if (act == 'edit') {
                                            _openCreateOrEditDialog(
                                              existing: profile,
                                            );
                                          } else if (act == 'primary') {
                                            notifier.setPrimaryWeeklyProfile(
                                              profile.isPrimary
                                                  ? null
                                                  : profile.id,
                                            );
                                          } else if (act == 'manual') {
                                            ref
                                                .read(settingsProvider.notifier)
                                                .setManualActiveRoutineId(
                                                  isManualThis
                                                      ? null
                                                      : profile.id,
                                                );
                                          } else if (act == 'delete') {
                                            _confirmDeleteProfile(profile);
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          PopupMenuItem(
                                            value: 'manual',
                                            child: Text(
                                              isManualThis
                                                  ? (isAr
                                                      ? 'إلغاء التفعيل اليدوي'
                                                      : 'Clear manual activation')
                                                  : (isAr
                                                      ? 'تفعيل الآن'
                                                      : 'Activate now'),
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'primary',
                                            child: Text(
                                              profile.isPrimary
                                                  ? (isAr
                                                      ? 'إلغاء كونه الرئيسي'
                                                      : 'Unset Primary')
                                                  : (isAr
                                                      ? 'تعيين كرئيسي'
                                                      : 'Set as Primary'),
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text(
                                              isAr
                                                  ? 'تعديل الاسم والتواريخ'
                                                  : 'Edit name & dates',
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text(
                                              isAr ? 'حذف' : 'Delete',
                                              style: const TextStyle(
                                                color: Colors.redAccent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      if (profile.isPrimary)
                                        _StatusBadge(
                                          label: isAr ? 'الرئيسي' : 'Primary',
                                          color: accent,
                                          isDark: isDark,
                                        ),
                                      if (isManualThis)
                                        _StatusBadge(
                                          label: isAr ? 'مفعّل يدوياً' : 'Manual Active',
                                          color: Colors.teal,
                                          isDark: isDark,
                                        ),
                                      if (profile.hasDateRange)
                                        _StatusBadge(
                                          label: profile.isPrimary
                                              ? (isAr
                                                  ? 'تاريخ معلّق: ${_fmtDate(profile.startDate!)} - ${_fmtDate(profile.endDate!)}'
                                                  : 'Paused dates: ${_fmtDate(profile.startDate!)} - ${_fmtDate(profile.endDate!)}')
                                              : '${_fmtDate(profile.startDate!)} - ${_fmtDate(profile.endDate!)}',
                                          color: isDark
                                              ? Colors.lightBlueAccent
                                              : const Color(0xFF0284C7),
                                          isDark: isDark,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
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
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;

  const _StatusBadge({
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isDark ? Colors.white : color,
        ),
      ),
    );
  }
}
