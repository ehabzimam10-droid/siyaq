import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/special_day_profile.dart';
import '../../../core/services/hijri_calendar_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import 'special_day_editor_screen.dart';

/// Hub for managing multiple named Special Days with scattered specific dates,
/// monthly/yearly Gregorian or Hijri recurrences, task counts, priority order,
/// and a full 24-hour timeline editor per Special Day.
class TemplatesManagerScreen extends ConsumerStatefulWidget {
  const TemplatesManagerScreen({super.key});

  @override
  ConsumerState<TemplatesManagerScreen> createState() =>
      _TemplatesManagerScreenState();
}

class _TemplatesManagerScreenState
    extends ConsumerState<TemplatesManagerScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatShortDate(DateTime d) {
    final settings = ref.read(settingsProvider);
    return HijriCalendarService.formatShortNumericOrHijri(
      d,
      calendarType: settings.calendarType,
      isArabic: context.isArabic,
      hijriOffsetDays: settings.hijriOffsetDays,
      hijriAutoAdjust: settings.hijriAutoAdjust,
    );
  }

  Future<void> _openCreateOrEditDialog({
    SpecialDayProfile? existing,
    String? presetName,
    String? presetRecurrenceType,
    List<int>? presetDays,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final nameCtrl = TextEditingController(
      text: existing?.name ?? presetName ?? '',
    );
    final selectedDates = List<String>.from(existing?.dates ?? const []);
    String recurrenceType =
        existing?.recurrenceType ?? presetRecurrenceType ?? 'none';
    final selectedDays = Set<int>.from(
      existing?.recurrenceDays ?? presetDays ?? const <int>[],
    );
    int selectedMonth = existing?.recurrenceMonth ?? 1;
    bool isEnabled = existing?.isEnabled ?? true;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final accent =
              isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
          final isHijriRec = recurrenceType == 'monthly_hijri' ||
              recurrenceType == 'yearly_hijri';
          final isYearly = recurrenceType == 'yearly_gregorian' ||
              recurrenceType == 'yearly_hijri';
          final maxDay = isHijriRec ? 30 : 31;

          Future<void> addSpecificDate() async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: ctx,
              initialDate: now.add(const Duration(days: 1)),
              firstDate: DateTime(now.year - 1),
              lastDate: DateTime(now.year + 10),
            );
            if (picked != null) {
              final key = SpecialDayProfile.dateKey(picked);
              if (!selectedDates.contains(key)) {
                setDialogState(() {
                  selectedDates.add(key);
                  selectedDates.sort();
                });
              }
            }
          }

          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              existing == null
                  ? (isAr ? 'يوم مميز جديد' : 'New Special Day')
                  : (isAr ? 'تعديل اليوم المميز' : 'Edit Special Day'),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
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
                        labelText: isAr ? 'اسم اليوم المميز' : 'Special Day Name',
                        hintText: isAr
                            ? 'مثال: الأيام البيض، يوم السفر، اجتماع شهري'
                            : 'e.g. White Days, Travel Day, Monthly Review',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Specific scattered dates section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            isAr
                                ? 'تواريخ محددة (يمكن إضافة أكثر من تاريخ)'
                                : 'Specific dates (multiple allowed)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF334155),
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: addSpecificDate,
                          icon: Icon(Icons.add_rounded, size: 16, color: accent),
                          label: Text(
                            isAr ? 'إضافة تاريخ' : 'Add date',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (selectedDates.isEmpty)
                      Text(
                        isAr
                            ? 'لم تُضف تواريخ متفرقة بعد (اختياري إذا استخدمت التكرار بالأسفل)'
                            : 'No specific dates added yet (optional if using recurrence)',
                        style: TextStyle(
                          fontSize: 11.5,
                          color:
                              isDark ? Colors.white38 : const Color(0xFF94A3B8),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: selectedDates.map((iso) {
                          final dt = DateTime.tryParse(iso);
                          final label = dt != null ? _formatShortDate(dt) : iso;
                          return InputChip(
                            label: Text(
                              label,
                              style: const TextStyle(fontSize: 11),
                            ),
                            onDeleted: () => setDialogState(
                              () => selectedDates.remove(iso),
                            ),
                          );
                        }).toList(),
                      ),

                    const SizedBox(height: 16),
                    Text(
                      isAr ? 'التكرار التلقائي' : 'Automatic Recurrence',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color:
                            isDark ? Colors.white70 : const Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: recurrenceType,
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
                      items: [
                        DropdownMenuItem(
                          value: 'none',
                          child: Text(isAr ? 'بدون تكرار' : 'No recurrence'),
                        ),
                        DropdownMenuItem(
                          value: 'monthly_gregorian',
                          child: Text(
                            isAr
                                ? 'شهري (بالتاريخ الميلادي)'
                                : 'Monthly (Gregorian)',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'monthly_hijri',
                          child: Text(
                            isAr
                                ? 'شهري (بالتاريخ الهجري)'
                                : 'Monthly (Hijri)',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'yearly_gregorian',
                          child: Text(
                            isAr
                                ? 'سنوي (بالتاريخ الميلادي)'
                                : 'Yearly (Gregorian)',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'yearly_hijri',
                          child: Text(
                            isAr
                                ? 'سنوي (بالتاريخ الهجري)'
                                : 'Yearly (Hijri)',
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setDialogState(() {
                            recurrenceType = v;
                            if (v == 'monthly_hijri' || v == 'yearly_hijri') {
                              selectedDays.removeWhere((d) => d > 30);
                            }
                          });
                        }
                      },
                    ),

                    if (isYearly) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: selectedMonth.clamp(1, 12),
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
                          labelText: isAr ? 'الشهر' : 'Month',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: List.generate(12, (idx) {
                          final m = idx + 1;
                          final label = isHijriRec
                              ? (isAr
                                  ? '$m - ${HijriDate.monthNamesAr[idx]}'
                                  : '$m - ${HijriDate.monthNamesEn[idx]}')
                              : '$m - ${DateFormat('MMMM', isAr ? 'ar' : 'en').format(DateTime(2026, m, 1))}';
                          return DropdownMenuItem(value: m, child: Text(label));
                        }),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => selectedMonth = v);
                        },
                      ),
                    ],

                    if (recurrenceType != 'none') ...[
                      const SizedBox(height: 12),
                      Text(
                        isAr
                            ? 'اختر يوم أو أيام الشهر (يمكن اختيار أكثر من يوم):'
                            : 'Select day(s) of month (multi-select):',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF475569),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 5,
                        runSpacing: 5,
                        children: List.generate(maxDay, (idx) {
                          final dayNum = idx + 1;
                          final isPicked = selectedDays.contains(dayNum);
                          return InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () {
                              setDialogState(() {
                                if (isPicked) {
                                  selectedDays.remove(dayNum);
                                } else {
                                  selectedDays.add(dayNum);
                                }
                              });
                            },
                            child: Container(
                              width: 34,
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isPicked
                                    ? accent
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : const Color(0xFFF1F5F9)),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: isPicked
                                      ? accent
                                      : (isDark
                                          ? Colors.white12
                                          : const Color(0xFFE2E8F0)),
                                ),
                              ),
                              child: Text(
                                '$dayNum',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isPicked
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isPicked
                                      ? (isDark
                                          ? const Color(0xFF0F172A)
                                          : Colors.white)
                                      : (isDark
                                          ? Colors.white70
                                          : const Color(0xFF334155)),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],

                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: isEnabled,
                      activeTrackColor: accent,
                      title: Text(
                        isAr ? 'مفعّل تلقائياً' : 'Active automatically',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onChanged: (v) => setDialogState(() => isEnabled = v),
                    ),
                  ],
                ),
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
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) {
                    SiyaqToast.show(
                      context,
                      isAr
                          ? 'يرجى كتابة اسم لليوم المميز'
                          : 'Please enter a name',
                      type: SiyaqToastType.warning,
                    );
                    return;
                  }
                  if (recurrenceType != 'none' && selectedDays.isEmpty) {
                    SiyaqToast.show(
                      context,
                      isAr
                          ? 'يرجى اختيار يوم واحد على الأقل للتكرار'
                          : 'Please pick at least one recurrence day',
                      type: SiyaqToastType.warning,
                    );
                    return;
                  }

                  final sortedDays = selectedDays.toList()..sort();
                  final notifier = ref.read(scheduleProvider.notifier);

                  if (existing == null) {
                    final created = await notifier.addSpecialDay(
                      SpecialDayProfile(
                        id: const Uuid().v4(),
                        name: name,
                        dates: selectedDates,
                        recurrenceType: recurrenceType,
                        recurrenceDays: sortedDays,
                        recurrenceMonth: isYearly ? selectedMonth : null,
                        isEnabled: isEnabled,
                      ),
                    );
                    if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                    if (mounted) {
                      SiyaqToast.show(
                        context,
                        isAr
                            ? 'تم إنشاء اليوم المميز! أضف مهامه الآن ✨'
                            : 'Special day created! Add tasks now ✨',
                        type: SiyaqToastType.success,
                      );
                      _openEditorFor(created);
                    }
                  } else {
                    await notifier.updateSpecialDay(
                      existing.copyWith(
                        name: name,
                        dates: selectedDates,
                        recurrenceType: recurrenceType,
                        recurrenceDays: sortedDays,
                        recurrenceMonth: isYearly ? selectedMonth : null,
                        clearRecurrenceMonth: !isYearly,
                        isEnabled: isEnabled,
                      ),
                    );
                    if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                    if (mounted) {
                      SiyaqToast.show(
                        context,
                        isAr ? 'تم حفظ التعديلات بنجاح' : 'Changes saved',
                        type: SiyaqToastType.success,
                      );
                    }
                  }
                },
                child: Text(isAr ? 'حفظ' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openEditorFor(SpecialDayProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SpecialDayEditorScreen(
          specialDayId: profile.id,
          onEditProfileMeta: () {
            final latest = ref
                .read(scheduleProvider)
                .specialDays
                .where((p) => p.id == profile.id)
                .firstOrNull;
            if (latest != null) {
              _openCreateOrEditDialog(existing: latest);
            }
          },
        ),
      ),
    );
  }

  Future<void> _confirmDelete(SpecialDayProfile profile) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(isAr ? 'حذف اليوم المميز؟' : 'Delete Special Day?'),
        content: Text(
          isAr
              ? 'سيتم حذف "${profile.name}" وجميع المهام المرتبطة به.'
              : '"${profile.name}" and all its tasks will be removed.',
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
            child: Text(context.l10n.deleteAction),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(scheduleProvider.notifier).deleteSpecialDay(profile.id);
      if (mounted) {
        SiyaqToast.show(
          context,
          isAr ? 'تم حذف اليوم المميز' : 'Special day deleted',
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
    final notifier = ref.read(scheduleProvider.notifier);
    final specialDays = scheduleState.specialDays;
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
            context.l10n.settingsTemplatesTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: accent,
          foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: Text(
            isAr ? 'يوم مميز جديد' : 'New Special Day',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          onPressed: () => _openCreateOrEditDialog(),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
                children: [
                  // Intro glass card + quick presets
                  SolariumGlassContainer(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: (isDark
                                        ? SiyaqColors.accentTeal
                                        : const Color(0xFF0D9488))
                                    .withValues(alpha: isDark ? 0.18 : 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                color: isDark
                                    ? SiyaqColors.accentTeal
                                    : const Color(0xFF0D9488),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr
                                        ? 'أيامك المميزة والمناسبات المتكررة'
                                        : 'Special Days & Recurring Events',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    isAr
                                        ? 'أنشئ يوماً مخصصاً لتواريخ متفرقة أو يتكرر شهرياً/سنوياً (هجري أو ميلادي)، وسيحلّ تلقائياً محل الجدول الأسبوعي في ذلك اليوم.'
                                        : 'Assign scattered dates or monthly/yearly Hijri or Gregorian recurrences to automatically override your weekly schedule.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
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
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ActionChip(
                              avatar: Icon(
                                Icons.dark_mode_rounded,
                                size: 15,
                                color: accent,
                              ),
                              label: Text(
                                isAr
                                    ? 'قالب سريع: الأيام البيض (13-15 هجري)'
                                    : 'Preset: White Days (13-15 Hijri)',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              onPressed: () => _openCreateOrEditDialog(
                                presetName: isAr ? 'الأيام البيض' : 'White Days',
                                presetRecurrenceType: 'monthly_hijri',
                                presetDays: const [13, 14, 15],
                              ),
                            ),
                            ActionChip(
                              avatar: Icon(
                                Icons.event_repeat_rounded,
                                size: 15,
                                color: isDark
                                    ? SiyaqColors.accentTeal
                                    : const Color(0xFF0D9488),
                              ),
                              label: Text(
                                isAr
                                    ? 'قالب سريع: يوم شهري ثابت'
                                    : 'Preset: Monthly Day',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              onPressed: () => _openCreateOrEditDialog(
                                presetName:
                                    isAr ? 'يوم المراجعة الشهري' : 'Monthly Day',
                                presetRecurrenceType: 'monthly_gregorian',
                                presetDays: const [1],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (specialDays.isEmpty)
                    SolariumGlassContainer(
                      padding: const EdgeInsets.symmetric(
                        vertical: 34,
                        horizontal: 20,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 46,
                            color: isDark
                                ? Colors.white30
                                : const Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            isAr
                                ? 'لا توجد أيام مميزة مضافة حتى الآن'
                                : 'No special days added yet',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isAr
                                ? 'اضغط على «يوم مميز جديد» بالأسفل أو اختر أحد القوالب السريعة بالأعلى للبدء.'
                                : 'Tap "New Special Day" below or choose a quick preset above to get started.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark
                                  ? Colors.white54
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      buildDefaultDragHandles: false,
                      itemCount: specialDays.length,
                      onReorder: (oldIndex, newIndex) =>
                          notifier.reorderSpecialDays(oldIndex, newIndex),
                      itemBuilder: (context, index) {
                        final sp = specialDays[index];
                        final taskCount =
                            notifier.tasksForSpecialDay(sp.id).length;
                        final summary = sp.summaryLabel(
                          calendarType: settings.calendarType,
                          isArabic: isAr,
                          hijriOffsetDays: settings.hijriOffsetDays,
                          hijriAutoAdjust: settings.hijriAutoAdjust,
                        );
                        final isTodayActive = sp.matchesDate(
                          DateTime.now(),
                          hijriOffsetDays: settings.hijriOffsetDays,
                          hijriAutoAdjust: settings.hijriAutoAdjust,
                        );

                        return Container(
                          key: ValueKey(sp.id),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: SolariumGlassContainer(
                            padding: const EdgeInsets.all(14),
                            customBorderColor: isTodayActive
                                ? (isDark
                                        ? SiyaqColors.accentTeal
                                        : const Color(0xFF0D9488))
                                    .withValues(alpha: 0.65)
                                : null,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _openEditorFor(sp),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ReorderableDragStartListener(
                                        index: index,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                          ),
                                          child: Icon(
                                            Icons.drag_indicator_rounded,
                                            size: 20,
                                            color: isDark
                                                ? Colors.white38
                                                : const Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          sp.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.bold,
                                            color: sp.isEnabled
                                                ? (isDark
                                                    ? Colors.white
                                                    : const Color(0xFF0F172A))
                                                : (isDark
                                                    ? Colors.white38
                                                    : const Color(0xFF94A3B8)),
                                          ),
                                        ),
                                      ),
                                      if (isTodayActive)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (isDark
                                                    ? SiyaqColors.accentTeal
                                                    : const Color(0xFF0D9488))
                                                .withValues(alpha: 0.18),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            isAr ? 'مطبّق اليوم' : 'Active today',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: isDark
                                                  ? SiyaqColors.accentTeal
                                                  : const Color(0xFF0F766E),
                                            ),
                                          ),
                                        ),
                                      const SizedBox(width: 4),
                                      Switch.adaptive(
                                        value: sp.isEnabled,
                                        activeTrackColor: accent,
                                        onChanged: (v) =>
                                            notifier.updateSpecialDay(
                                          sp.copyWith(isEnabled: v),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      start: 30,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.event_note_rounded,
                                              size: 14,
                                              color: isDark
                                                  ? Colors.white54
                                                  : const Color(0xFF64748B),
                                            ),
                                            const SizedBox(width: 5),
                                            Expanded(
                                              child: Text(
                                                summary,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: isDark
                                                      ? Colors.white70
                                                      : const Color(0xFF475569),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: accent.withValues(
                                                  alpha: isDark ? 0.18 : 0.12,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                isAr
                                                    ? '$taskCount مهام'
                                                    : '$taskCount tasks',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: accent,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              isAr
                                                  ? 'اضغط لتعديل المهام ←'
                                                  : 'Tap to edit tasks →',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: isDark
                                                    ? SiyaqColors.accentTeal
                                                    : const Color(0xFF0D9488),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const Spacer(),
                                            IconButton(
                                              icon: Icon(
                                                Icons.edit_outlined,
                                                size: 18,
                                                color: accent,
                                              ),
                                              tooltip: isAr
                                                  ? 'تعديل التواريخ والاسم'
                                                  : 'Edit dates & name',
                                              constraints:
                                                  const BoxConstraints(),
                                              padding: const EdgeInsets.all(6),
                                              style: IconButton.styleFrom(
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                              ),
                                              onPressed: () =>
                                                  _openCreateOrEditDialog(
                                                existing: sp,
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                                size: 18,
                                                color: Colors.redAccent,
                                              ),
                                              tooltip: context.l10n.deleteAction,
                                              constraints:
                                                  const BoxConstraints(),
                                              padding: const EdgeInsets.all(6),
                                              style: IconButton.styleFrom(
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                              ),
                                              onPressed: () =>
                                                  _confirmDelete(sp),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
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
