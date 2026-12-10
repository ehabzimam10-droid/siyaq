import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/worship_reminder.dart';
import '../../../core/services/app_analytics_service.dart';
import '../../../core/services/meeqaf_native_bridge.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/fluid_background.dart';
import '../../../core/widgets/floating_app_bar.dart';
import '../../../core/widgets/siyaq_toast.dart';
import '../../../core/widgets/solarium_glass_container.dart';
import '../providers/settings_provider.dart';

class NotificationsSettingsScreen extends ConsumerStatefulWidget {
  const NotificationsSettingsScreen({super.key});

  @override
  ConsumerState<NotificationsSettingsScreen> createState() =>
      _NotificationsSettingsScreenState();
}

class _NotificationsSettingsScreenState
    extends ConsumerState<NotificationsSettingsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _sendingTest = false;

  @override
  void initState() {
    super.initState();
    AppAnalyticsService.trackFeatureUsed('notifications');
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickSystemSound() async {
    final isAr = context.isArabic;
    if (!MeeqafNativeBridge.isAndroid) {
      SiyaqToast.show(
        context,
        isAr
            ? 'اختيار الصوت المخصص متاح على تطبيق الأندرويد.'
            : 'Custom sound picking is available on Android.',
        type: SiyaqToastType.info,
      );
      return;
    }
    final currentUri = ref.read(settingsProvider).customSoundUri;
    final picked = await MeeqafNativeBridge.pickSystemNotificationSound(
      currentUri: currentUri,
    );
    if (picked != null && mounted) {
      await ref.read(settingsProvider.notifier).setCustomNotificationSound(
            uri: picked.uri,
            name: picked.name,
          );
      if (mounted) {
        SiyaqToast.show(
          context,
          isAr
              ? 'تم اعتماد النغمة: ${picked.name}'
              : 'Sound set to: ${picked.name}',
          type: SiyaqToastType.success,
        );
      }
    }
  }

  Future<void> _pickAudioFile() async {
    final isAr = context.isArabic;
    if (!MeeqafNativeBridge.isAndroid) {
      SiyaqToast.show(
        context,
        isAr
            ? 'اختيار ملف صوتي من الجهاز متاح على تطبيق الأندرويد.'
            : 'Device audio file selection is available on Android.',
        type: SiyaqToastType.info,
      );
      return;
    }
    final picked = await MeeqafNativeBridge.pickDeviceAudioFile();
    if (picked != null && mounted) {
      await ref.read(settingsProvider.notifier).setCustomNotificationSound(
            uri: picked.uri,
            name: picked.name,
          );
      if (mounted) {
        SiyaqToast.show(
          context,
          isAr
              ? 'تم اختيار الصوت من جهازك: ${picked.name}'
              : 'Custom audio selected: ${picked.name}',
          type: SiyaqToastType.success,
        );
      }
    }
  }

  Future<void> _sendTestNotification() async {
    final isAr = context.isArabic;
    if (!NotificationService.isSupportedMobile) {
      SiyaqToast.show(
        context,
        isAr
            ? 'تجربة الإشعارات الفورية تعمل على الجوال (الأندرويد).'
            : 'Live push notification testing runs on mobile devices.',
        type: SiyaqToastType.info,
      );
      return;
    }
    setState(() => _sendingTest = true);
    try {
      await NotificationService.sendTestNotification(
        settings: ref.read(settingsProvider),
        isArabic: isAr,
      );
      if (mounted) {
        SiyaqToast.show(
          context,
          isAr
              ? 'تم إرسال تنبيه تجريبي الآن — تفقد شريط الإشعارات 🔔'
              : 'Test notification sent — check your notification shade 🔔',
          type: SiyaqToastType.success,
        );
      }
    } finally {
      if (mounted) setState(() => _sendingTest = false);
    }
  }

  Future<void> _showAddCustomOffsetDialog() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
    final controller = TextEditingController();
    String? errorText;

    final added = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            isAr ? 'إضافة وقت تنبيه مخصص' : 'Add Custom Pre-Reminder',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isAr
                    ? 'اكتب عدد الدقائق قبل الموعد (من 1 إلى 120 دقيقة، مثال: 7 أو 20):'
                    : 'Enter minutes before the event (1 to 120 min, e.g. 7 or 20):',
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? Colors.white70 : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  hintText: isAr ? 'مثال: 7' : 'e.g. 7',
                  suffixText: isAr ? 'دقيقة' : 'min',
                  errorText: errorText,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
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
              onPressed: () {
                final val = int.tryParse(controller.text.trim());
                if (val == null || val < 1 || val > 120) {
                  setDState(() {
                    errorText = isAr
                        ? 'أدخل رقماً صحيحاً بين 1 و 120'
                        : 'Enter a number between 1 and 120';
                  });
                  return;
                }
                Navigator.pop(ctx, val);
              },
              child: Text(isAr ? 'إضافة' : 'Add'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();

    if (added != null && mounted) {
      final current = ref.read(settingsProvider).reminderOffsetsMinutes;
      if (!current.contains(added)) {
        await ref
            .read(settingsProvider.notifier)
            .setReminderOffsetsMinutes([...current, added]);
      }
      if (mounted) {
        SiyaqToast.show(
          context,
          isAr
              ? 'تمت إضافة تنبيه قبل $added دقيقة ✨'
              : 'Added reminder $added min before ✨',
          type: SiyaqToastType.success,
        );
      }
    }
  }

  Future<void> _pickCustomAdhanAudio() async {
    final isAr = context.isArabic;
    if (!MeeqafNativeBridge.isAndroid) {
      SiyaqToast.show(
        context,
        isAr
            ? 'اختيار صوت أذان مخصص متاح على تطبيق الأندرويد.'
            : 'Custom Adhan audio selection is available on Android.',
        type: SiyaqToastType.info,
      );
      return;
    }
    final picked = await MeeqafNativeBridge.pickDeviceAudioFile();
    if (picked != null && mounted) {
      await ref.read(settingsProvider.notifier).setCustomPrayerSound(
            uri: picked.uri,
            name: picked.name,
          );
      if (mounted) {
        SiyaqToast.show(
          context,
          isAr
              ? 'تم اعتماد صوت الأذان: ${picked.name}'
              : 'Adhan sound set to: ${picked.name}',
          type: SiyaqToastType.success,
        );
      }
    }
  }

  Future<void> _pickWorshipTime(WorshipReminder item) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: item.hour, minute: item.minute),
    );
    if (picked != null && mounted) {
      await ref.read(settingsProvider.notifier).upsertWorshipReminder(
            item.copyWith(
              hour: picked.hour,
              minute: picked.minute,
              enabled: true,
            ),
          );
    }
  }

  Future<void> _showAddCustomWorshipDialog() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
    final titleCtrl = TextEditingController();
    TimeOfDay selectedTime = const TimeOfDay(hour: 22, minute: 30);

    final created = await showDialog<WorshipReminder>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            isAr ? 'إضافة تنبيه عبادة جديد' : 'Add Worship Reminder',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: titleCtrl,
                autofocus: true,
                maxLength: 50,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  labelText: isAr ? 'اسم العبادة' : 'Worship Name',
                  hintText: isAr
                      ? 'مثال: ورد القرآن، قيام الليل، صلاة الوتر...'
                      : 'e.g. Witr, Qiyam, Quran reading...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final t = await showTimePicker(
                    context: dCtx,
                    initialTime: selectedTime,
                  );
                  if (t != null) {
                    setDState(() => selectedTime = t);
                  }
                },
                icon: Icon(Icons.access_time_rounded, color: accent),
                label: Text(
                  '${isAr ? 'الوقت:' : 'Time:'} ${selectedTime.format(dCtx)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor:
                    isDark ? const Color(0xFF0F172A) : Colors.white,
              ),
              onPressed: () {
                final clean = titleCtrl.text.trim();
                if (clean.isEmpty) return;
                Navigator.pop(
                  ctx,
                  WorshipReminder(
                    id: 'custom_${const Uuid().v4().substring(0, 8)}',
                    title: clean,
                    hour: selectedTime.hour,
                    minute: selectedTime.minute,
                    enabled: true,
                    iconKey: 'custom',
                    isCustom: true,
                  ),
                );
              },
              child: Text(isAr ? 'إضافة' : 'Add'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();

    if (created != null && mounted) {
      await ref.read(settingsProvider.notifier).upsertWorshipReminder(created);
      if (mounted) {
        SiyaqToast.show(
          context,
          isAr ? 'تمت إضافة تذكير «${created.title}» ✨' : 'Added "${created.title}" ✨',
          type: SiyaqToastType.success,
        );
      }
    }
  }

  Future<void> _pinWidget(String type) async {
    final isAr = context.isArabic;
    if (!MeeqafNativeBridge.isAndroid) {
      SiyaqToast.show(
        context,
        isAr
            ? 'ودجت الشاشة الرئيسية متاح على جوال الأندرويد.'
            : 'Home Screen Widgets are available on Android.',
        type: SiyaqToastType.info,
      );
      return;
    }
    final requested = await MeeqafNativeBridge.requestPinHomeWidget(type);
    AppAnalyticsService.trackFeatureUsed('widgets', isWidgetPin: true);
    if (!mounted) return;
    if (requested) {
      SiyaqToast.show(
        context,
        isAr
            ? 'أكّد إضافة الودجت من النافذة الظاهرة على الشاشة ✨'
            : 'Confirm adding the widget from the system prompt ✨',
        type: SiyaqToastType.success,
      );
    } else {
      SiyaqToast.show(
        context,
        isAr
            ? 'اضغط مطولاً على الشاشة الرئيسية ← الأدوات (Widgets) ← ميقاف.'
            : 'Long-press your Home Screen → Widgets → Meeqaf.',
        type: SiyaqToastType.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);
    final teal = isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);

    return FluidBackground(
      isDark: isDark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: FloatingAppBar(
          scrollController: _scrollController,
          showBackButton: true,
          title: Text(
            isAr ? 'الإشعارات والتنبيهات والودجت' : 'Notifications & Widgets',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.of(context).padding.top + 92,
                  16,
                  48,
                ),
                children: [
                  // 1. Master Notification Control + Instant Test
                  SolariumGlassContainer(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          value: settings.notificationsEnabled,
                          activeTrackColor: accent,
                          secondary: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: accent.withValues(
                                alpha: isDark ? 0.18 : 0.13,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.notifications_active_rounded,
                              color: accent,
                              size: 22,
                            ),
                          ),
                          title: Text(
                            isAr
                                ? 'تفعيل الإشعارات والتنبيهات'
                                : 'Enable Notifications & Reminders',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          subtitle: Text(
                            isAr
                                ? 'تذكير ذكي بمواقيت الصلاة وبداية ونهاية مهامك'
                                : 'Smart reminders for prayer times and daily tasks',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          onChanged: (val) async {
                            await notifier.setNotificationsEnabled(val);
                            if (val) {
                              await NotificationService.requestPermissions();
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: isDark
                                ? const Color(0xFF0F172A)
                                : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _sendingTest ? null : _sendTestNotification,
                          icon: _sendingTest
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.notifications_outlined,
                                  size: 18,
                                ),
                          label: Text(
                            isAr
                                ? 'تجربة التنبيه والصوت الآن'
                                : 'Send Test Notification Now',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Notification Types & Timing
                  Opacity(
                    opacity: settings.notificationsEnabled ? 1.0 : 0.5,
                    child: IgnorePointer(
                      ignoring: !settings.notificationsEnabled,
                      child: SolariumGlassContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr
                                  ? 'أنواع التنبيهات ومواعيدها'
                                  : 'Alert Types & Timing',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              value: settings.prayerNotificationsEnabled,
                              activeTrackColor: teal,
                              title: Text(
                                isAr
                                    ? 'تنبيهات مواقيت الصلاة'
                                    : 'Prayer Time Alerts',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                isAr
                                    ? 'تنبيه قبل الصلاة وعند دخول وقت الأذان'
                                    : 'Alert before and at each prayer time',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isDark
                                      ? Colors.white60
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              onChanged: notifier.setPrayerNotificationsEnabled,
                            ),
                            Divider(
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFE2E8F0),
                            ),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              value: settings.taskStartNotificationsEnabled,
                              activeTrackColor: accent,
                              title: Text(
                                isAr
                                    ? 'تذكير بداية المهام'
                                    : 'Task Start Reminders',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                isAr
                                    ? 'يذكّرك قبل المهمة وعند وقت بدئها'
                                    : 'Reminds you ahead of and at each task start',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isDark
                                      ? Colors.white60
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              onChanged:
                                  notifier.setTaskStartNotificationsEnabled,
                            ),
                            Divider(
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFE2E8F0),
                            ),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              value: settings.taskEndConfirmationEnabled,
                              activeTrackColor: teal,
                              title: Text(
                                isAr
                                    ? 'سؤال الإنجاز السريع بعد انتهاء المهمة'
                                    : 'Quick Completion Prompt at Task End',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                isAr
                                    ? 'يرسل إشعاراً بزرّي «تم الإنجاز ✓» و«لم تُنجز ✕» لتحديث مهمتك مباشرة دون فتح التطبيق'
                                    : 'Sends interactive Done ✓ / Skip ✕ buttons right in the notification shade',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isDark
                                      ? Colors.white60
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              onChanged:
                                  notifier.setTaskEndConfirmationEnabled,
                            ),
                            Divider(
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFE2E8F0),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isAr
                                  ? 'التنبيه المسبق قبل الموعد (يمكن اختيار أكثر من وقت)'
                                  : 'Pre-reminder Lead Times (Select Multiple)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              settings.reminderOffsetsMinutes.isEmpty
                                  ? (isAr
                                      ? 'الحالي: تنبيه عند دخول الموعد فقط'
                                      : 'Active: At start time only')
                                  : (isAr
                                      ? 'التنبيهات النشطة: ${settings.reminderOffsetsMinutes.map((m) => 'قبل $m د').join('، ')}'
                                      : 'Active: ${settings.reminderOffsetsMinutes.map((m) => '${m}m before').join(', ')}'),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Builder(
                              builder: (_) {
                                const presets = [5, 10, 15, 30, 60];
                                final activeOffsets =
                                    settings.reminderOffsetsMinutes;
                                final customOffsets = activeOffsets
                                    .where((m) => !presets.contains(m))
                                    .toList();
                                return Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    ChoiceChip(
                                      label: Text(
                                        isAr
                                            ? 'عند الموعد فقط'
                                            : 'At start only',
                                      ),
                                      selected: activeOffsets.isEmpty,
                                      selectedColor: accent.withValues(
                                        alpha: isDark ? 0.3 : 0.22,
                                      ),
                                      onSelected: (_) => notifier
                                          .setReminderOffsetsMinutes(const []),
                                    ),
                                    ...presets.map((mins) {
                                      final sel = activeOffsets.contains(mins);
                                      return FilterChip(
                                        label: Text(
                                          isAr ? 'قبل $mins د' : '${mins}m',
                                        ),
                                        selected: sel,
                                        selectedColor: accent.withValues(
                                          alpha: isDark ? 0.3 : 0.22,
                                        ),
                                        checkmarkColor: accent,
                                        onSelected: (_) =>
                                            notifier.toggleReminderOffset(mins),
                                      );
                                    }),
                                    ...customOffsets.map((mins) {
                                      return InputChip(
                                        label: Text(
                                          isAr ? 'قبل $mins د' : '${mins}m',
                                        ),
                                        selected: true,
                                        selectedColor: teal.withValues(
                                          alpha: isDark ? 0.3 : 0.2,
                                        ),
                                        deleteIconColor: isDark
                                            ? Colors.white70
                                            : const Color(0xFF334155),
                                        onDeleted: () =>
                                            notifier.toggleReminderOffset(mins),
                                      );
                                    }),
                                    ActionChip(
                                      avatar: Icon(
                                        Icons.add_alarm_rounded,
                                        size: 16,
                                        color: teal,
                                      ),
                                      label: Text(
                                        isAr ? 'وقت مخصص +' : '+ Custom',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: teal,
                                        ),
                                      ),
                                      onPressed: _showAddCustomOffsetDialog,
                                    ),
                                  ],
                                );
                              },
                            ),
                            Divider(
                              height: 24,
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFE2E8F0),
                            ),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              value: settings.respectSleepQuietHours,
                              activeTrackColor: Colors.indigoAccent,
                              title: Text(
                                isAr
                                    ? 'كتم تنبيهات المهام أثناء وقت النوم'
                                    : 'Mute Task Alerts During Sleep',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                isAr
                                    ? 'يحترم أوقات النوم المجدولة تلقائياً بدون إزعاج'
                                    : 'Automatically silences task reminders during scheduled sleep blocks',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isDark
                                      ? Colors.white60
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              onChanged: notifier.setRespectSleepQuietHours,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2b. Advanced Prayer Adhan Sound, Alert Timing & Extra Worship Reminders
                  Opacity(
                    opacity: settings.notificationsEnabled ? 1.0 : 0.5,
                    child: IgnorePointer(
                      ignoring: !settings.notificationsEnabled,
                      child: SolariumGlassContainer(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.mosque_rounded,
                                    color: accent, size: 21),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isAr
                                        ? 'تخصيص تنبيهات الصلاة والأذان والعبادات'
                                        : 'Prayer Adhan, Timing & Worship Alerts',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              isAr
                                  ? 'صوت الأذان عند دخول وقت الصلاة'
                                  : 'Adhan Sound at Prayer Time',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _adhanChoiceChip(
                                  label: isAr ? 'أذان كلاسيكي' : 'Classic Adhan',
                                  selected: settings.prayerSoundMode ==
                                      'adhan_classic',
                                  accent: accent,
                                  isDark: isDark,
                                  onSelect: () => notifier
                                      .setPrayerSoundMode('adhan_classic'),
                                  onPreview: () => MeeqafNativeBridge
                                      .previewRawSound('adhan_classic'),
                                ),
                                _adhanChoiceChip(
                                  label: isAr ? 'أذان نديّ' : 'Melodic Adhan',
                                  selected: settings.prayerSoundMode ==
                                      'adhan_melodic',
                                  accent: accent,
                                  isDark: isDark,
                                  onSelect: () => notifier
                                      .setPrayerSoundMode('adhan_melodic'),
                                  onPreview: () => MeeqafNativeBridge
                                      .previewRawSound('adhan_melodic'),
                                ),
                                ChoiceChip(
                                  label: Text(
                                    isAr ? 'نفس صوت المهام' : 'Same as tasks',
                                  ),
                                  selected: settings.prayerSoundMode == 'same',
                                  selectedColor: accent.withValues(
                                    alpha: isDark ? 0.3 : 0.22,
                                  ),
                                  onSelected: (_) =>
                                      notifier.setPrayerSoundMode('same'),
                                ),
                                _adhanChoiceChip(
                                  label: settings.prayerSoundMode == 'custom' &&
                                          settings.customPrayerSoundName != null
                                      ? settings.customPrayerSoundName!
                                      : (isAr
                                          ? 'أذان من جهازك'
                                          : 'Custom Adhan'),
                                  selected: settings.prayerSoundMode == 'custom',
                                  accent: teal,
                                  isDark: isDark,
                                  onSelect: _pickCustomAdhanAudio,
                                  onPreview:
                                      settings.customPrayerSoundUri != null
                                          ? () => MeeqafNativeBridge.previewSound(
                                              settings.customPrayerSoundUri)
                                          : null,
                                ),
                              ],
                            ),
                            Divider(
                              height: 24,
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFE2E8F0),
                            ),
                            Text(
                              isAr
                                  ? 'توقيت تنبيه الصلاة'
                                  : 'Prayer Alert Timing',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isAr
                                  ? 'اختر هل يُنبّهك عند وقت الأذان الفعلي، أو عند بداية وقت الصلاة الذي خصّصته في إعدادات الصلوات، أو الاثنين معاً.'
                                  : 'Choose alerts at actual Adhan, your manually offset prayer start time, or both.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isDark
                                    ? Colors.white60
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ChoiceChip(
                                  label: Text(
                                    isAr ? 'الوقت الفعلي للأذان' : 'Actual Adhan',
                                  ),
                                  selected:
                                      settings.prayerAlertTimingMode == 'actual',
                                  selectedColor: accent.withValues(
                                    alpha: isDark ? 0.3 : 0.22,
                                  ),
                                  onSelected: (_) => notifier
                                      .setPrayerAlertTimingMode('actual'),
                                ),
                                ChoiceChip(
                                  label: Text(
                                    isAr
                                        ? 'الوقت الذي حددته يدوياً'
                                        : 'Manual Offset Time',
                                  ),
                                  selected: settings.prayerAlertTimingMode ==
                                      'configured',
                                  selectedColor: accent.withValues(
                                    alpha: isDark ? 0.3 : 0.22,
                                  ),
                                  onSelected: (_) => notifier
                                      .setPrayerAlertTimingMode('configured'),
                                ),
                                ChoiceChip(
                                  label: Text(
                                    isAr ? 'الاثنين معاً' : 'Both Times',
                                  ),
                                  selected:
                                      settings.prayerAlertTimingMode == 'both',
                                  selectedColor: teal.withValues(
                                    alpha: isDark ? 0.3 : 0.22,
                                  ),
                                  onSelected: (_) =>
                                      notifier.setPrayerAlertTimingMode('both'),
                                ),
                              ],
                            ),
                            Divider(
                              height: 24,
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFE2E8F0),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    isAr
                                        ? 'تنبيهات العبادات الإضافية (الوتر، قيام الليل...)'
                                        : 'Extra Worship Reminders (Witr, Qiyam...)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _showAddCustomWorshipDialog,
                                  icon: Icon(Icons.add_rounded,
                                      size: 17, color: teal),
                                  label: Text(
                                    isAr ? 'إضافة عبادة' : 'Add',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: teal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ...settings.extraWorshipReminders.map((w) {
                              final tLabel =
                                  TimeOfDay(hour: w.hour, minute: w.minute)
                                      .format(context);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.05)
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: w.enabled
                                        ? teal.withValues(alpha: 0.45)
                                        : (isDark
                                            ? Colors.white12
                                            : const Color(0xFFE2E8F0)),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.nights_stay_rounded,
                                      size: 18,
                                      color: w.enabled ? accent : Colors.grey,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        w.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => _pickWorshipTime(w),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accent.withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          tLabel,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.bold,
                                            color: accent,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Switch.adaptive(
                                      value: w.enabled,
                                      activeTrackColor: teal,
                                      onChanged: (val) => notifier
                                          .toggleWorshipReminder(w.id, val),
                                    ),
                                    if (w.isCustom)
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                          color: Colors.redAccent,
                                        ),
                                        onPressed: () => notifier
                                            .removeWorshipReminder(w.id),
                                      ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Sound Customization (Default / Silent / Custom Device Sound)
                  SolariumGlassContainer(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.music_note_rounded,
                                color: accent, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isAr
                                    ? 'صوت التنبيهات والنغمة المخصصة'
                                    : 'Notification Sound & Custom Tone',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _soundModeChip(
                              label: isAr ? 'الافتراضي' : 'Default',
                              icon: Icons.volume_up_rounded,
                              selected:
                                  settings.notificationSoundMode == 'default',
                              accent: accent,
                              isDark: isDark,
                              onTap: () =>
                                  notifier.setNotificationSoundMode('default'),
                            ),
                            const SizedBox(width: 8),
                            _soundModeChip(
                              label: isAr ? 'صامت' : 'Silent',
                              icon: Icons.volume_off_rounded,
                              selected:
                                  settings.notificationSoundMode == 'silent',
                              accent: accent,
                              isDark: isDark,
                              onTap: () =>
                                  notifier.setNotificationSoundMode('silent'),
                            ),
                            const SizedBox(width: 8),
                            _soundModeChip(
                              label: isAr ? 'صوت مخصص' : 'Custom',
                              icon: Icons.audio_file_rounded,
                              selected:
                                  settings.notificationSoundMode == 'custom',
                              accent: accent,
                              isDark: isDark,
                              onTap: () {
                                if (settings.customSoundUri != null &&
                                    settings.customSoundUri!.isNotEmpty) {
                                  notifier.setNotificationSoundMode('custom');
                                } else {
                                  _pickAudioFile();
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.graphic_eq_rounded,
                                  size: 18, color: teal),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  settings.notificationSoundMode == 'silent'
                                      ? (isAr
                                          ? 'الحالي: صامت بدون صوت'
                                          : 'Current: Silent')
                                      : settings.notificationSoundMode ==
                                                  'custom' &&
                                              settings.customSoundName != null
                                          ? (isAr
                                              ? 'الصوت المختار: ${settings.customSoundName}'
                                              : 'Selected: ${settings.customSoundName}')
                                          : (isAr
                                              ? 'الحالي: نغمة الإشعارات الافتراضية'
                                              : 'Current: System default tone'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              if (settings.notificationSoundMode != 'silent')
                                IconButton(
                                  icon: Icon(Icons.play_circle_fill_rounded,
                                      color: accent),
                                  tooltip: isAr ? 'استماع' : 'Preview',
                                  onPressed: () =>
                                      MeeqafNativeBridge.previewSound(
                                    settings.notificationSoundMode == 'custom'
                                        ? settings.customSoundUri
                                        : null,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accent,
                                side: BorderSide(
                                    color: accent.withValues(alpha: 0.5)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _pickAudioFile,
                              icon: const Icon(Icons.folder_open_rounded,
                                  size: 17),
                              label: Text(
                                isAr
                                    ? 'اختيار صوت من جهازك'
                                    : 'Pick Audio File',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: teal,
                                side: BorderSide(
                                    color: teal.withValues(alpha: 0.5)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _pickSystemSound,
                              icon: const Icon(Icons.library_music_rounded,
                                  size: 17),
                              label: Text(
                                isAr
                                    ? 'نغمات النظام'
                                    : 'System Tones',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 4. Interactive Android Home Screen Widgets Section
                  SolariumGlassContainer(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.widgets_rounded, color: teal, size: 21),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isAr
                                    ? 'ودجت الشاشة الرئيسية التفاعلي'
                                    : 'Interactive Home Screen Widgets',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAr
                              ? 'ودجتات زجاجية أنيقة تتكيف تلقائياً مع الوضع الفاتح والداكن لجهازك — اختر الشكل الذي يناسب شاشتك الرئيسية وأضفه بضغطة زر.'
                              : 'Frosted glass widgets that automatically adapt to your device Light & Dark Mode — pick any style and add it in one tap.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.45,
                            color: isDark
                                ? Colors.white60
                                : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Visual Mini Preview (Adapts to Light/Dark Mode just like Home Screen)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: isDark
                                  ? const [
                                      Color(0xCC162540),
                                      Color(0xC20B172A),
                                    ]
                                  : const [
                                      Color(0xEBFFFFFF),
                                      Color(0xD8EEF2F9),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isDark
                                  ? SiyaqColors.accentGold
                                      .withValues(alpha: 0.4)
                                  : const Color(0xFFCBD5E1),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      isAr ? '🕌 مواقيت الصلاة' : '🕌 Prayer Times',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: accent,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      isAr ? 'تكيف تلقائي فاتح/داكن' : 'Auto Day/Night',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isDark
                                            ? Colors.white54
                                            : const Color(0xFF64748B),
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _previewPrayerCell(isAr ? 'الفجر' : 'Fajr', '4:42', isDark: isDark, active: false),
                                  const SizedBox(width: 4),
                                  _previewPrayerCell(isAr ? 'الظهر' : 'Dhuhr', '12:08', isDark: isDark, active: false),
                                  const SizedBox(width: 4),
                                  _previewPrayerCell(isAr ? 'العصر' : 'Asr', '3:32', isDark: isDark, active: true),
                                  const SizedBox(width: 4),
                                  _previewPrayerCell(isAr ? 'المغرب' : 'Maghrib', '5:56', isDark: isDark, active: false),
                                  const SizedBox(width: 4),
                                  _previewPrayerCell(isAr ? 'العشاء' : 'Isha', '7:26', isDark: isDark, active: false),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        _widgetPinCard(
                          icon: Icons.mosque_rounded,
                          title: isAr
                              ? 'ودجت مواقيت الصلاة فقط (4×1)'
                              : 'Prayer Times Only Widget (4x1)',
                          subtitle: isAr
                              ? 'يعرض الصلوات الخمس بجانب بعضها مع إبراز الصلاة القادمة باللون الذهبي'
                              : 'Shows all 5 prayers side-by-side with the next prayer highlighted',
                          color: accent,
                          isDark: isDark,
                          badge: isAr ? 'جديد' : 'NEW',
                          onTap: () => _pinWidget('prayers'),
                        ),
                        const SizedBox(height: 8),
                        _widgetPinCard(
                          icon: Icons.view_agenda_rounded,
                          title: isAr
                              ? 'ودجت مهام اليوم والصلاة (4×2)'
                              : 'Today Tasks & Prayer Widget (4x2)',
                          subtitle: isAr
                              ? 'الصلاة القادمة + أهم 4 مهام مع زر إنجاز فوري من الشاشة الرئيسية'
                              : 'Next prayer + top 4 tasks with instant 1-tap check-off',
                          color: teal,
                          isDark: isDark,
                          onTap: () => _pinWidget('tasks'),
                        ),
                        const SizedBox(height: 8),
                        _widgetPinCard(
                          icon: Icons.donut_large_rounded,
                          title: isAr
                              ? 'ودجت إنجاز اليوم والإحصاءات (2×2)'
                              : 'Today Progress & Stats Widget (2x2)',
                          subtitle: isAr
                              ? 'نسبة الإنجاز المئوية + شريط التقدم + المهام المتبقية والصلاة القادمة'
                              : 'Completion percentage, progress bar, remaining count & next prayer',
                          color: const Color(0xFF0EA5E9),
                          isDark: isDark,
                          badge: isAr ? 'جديد' : 'NEW',
                          onTap: () => _pinWidget('progress'),
                        ),
                        const SizedBox(height: 8),
                        _widgetPinCard(
                          icon: Icons.calendar_view_day_rounded,
                          title: isAr
                              ? 'ودجت الأجندة اليومية الكاملة (4×3)'
                              : 'Full Daily Agenda Widget (4x3)',
                          subtitle: isAr
                              ? 'قائمة موسّعة حتى 6 مهام متتالية مع تفاعل مباشر وتنبيه المهام الفائتة'
                              : 'Expanded list of up to 6 interactive tasks with overdue highlight',
                          color: const Color(0xFF8B5CF6),
                          isDark: isDark,
                          badge: isAr ? 'جديد' : 'NEW',
                          onTap: () => _pinWidget('agenda'),
                        ),
                        const SizedBox(height: 8),
                        _widgetPinCard(
                          icon: Icons.crop_square_rounded,
                          title: isAr
                              ? 'الودجت المصغّر للمهمة الحالية (2×2)'
                              : 'Compact Current Task Widget (2x2)',
                          subtitle: isAr
                              ? 'مربع أنيق يعرض مهمتك الحالية والصلاة القادمة مع زر تم الإنجاز'
                              : 'Minimal tile showing your current task, next prayer & Done button',
                          color: accent,
                          isDark: isDark,
                          onTap: () => _pinWidget('compact'),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isAr
                              ? 'تلميح: يمكنك أيضاً إضافتها بالضغط المطوّل على الشاشة الرئيسية ← الأدوات (Widgets) ← ميقاف، وتكبيرها أو تصغيرها بحرية.'
                              : 'Tip: You can also long-press your Home Screen → Widgets → Meeqaf and resize them freely.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? Colors.white54
                                : const Color(0xFF64748B),
                          ),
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
    );
  }

  Widget _adhanChoiceChip({
    required String label,
    required bool selected,
    required Color accent,
    required bool isDark,
    required VoidCallback onSelect,
    VoidCallback? onPreview,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: selected
            ? accent.withValues(alpha: isDark ? 0.24 : 0.16)
            : (isDark
                ? Colors.white.withValues(alpha: 0.05)
                : const Color(0xFFF8FAFC)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? accent
              : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onSelect,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            ),
          ),
          if (onPreview != null)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onPreview,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                child: Icon(
                  Icons.play_circle_fill_rounded,
                  size: 19,
                  color: accent,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _previewPrayerCell(
    String name,
    String time, {
    required bool isDark,
    required bool active,
  }) {
    final gold = isDark ? SiyaqColors.accentGold : const Color(0xFFB45309);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
        decoration: BoxDecoration(
          color: active
              ? SiyaqColors.accentGold.withValues(alpha: isDark ? 0.24 : 0.18)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.72)),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: active
                ? gold.withValues(alpha: 0.75)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : const Color(0xFFE2E8F0)),
          ),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: active
                      ? gold
                      : (isDark ? Colors.white70 : const Color(0xFF475569)),
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                time,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: active
                      ? (isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E))
                      : (isDark ? Colors.white : const Color(0xFF0F172A)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _widgetPinCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool isDark,
    String? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: color.withValues(alpha: isDark ? 0.42 : 0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.18 : 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.add_circle_outline_rounded, color: color, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _soundModeChip({
    required String label,
    required IconData icon,
    required bool selected,
    required Color accent,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: isDark ? 0.22 : 0.14)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected
                  ? accent
                  : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? accent
                    : (isDark ? Colors.white60 : const Color(0xFF64748B)),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected
                      ? (isDark ? Colors.white : const Color(0xFF0F172A))
                      : (isDark ? Colors.white70 : const Color(0xFF475569)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
