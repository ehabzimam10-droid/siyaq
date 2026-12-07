import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/l10n_ext.dart';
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
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 48),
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
                                  ? 'التنبيه المسبق قبل الموعد'
                                  : 'Pre-reminder Lead Time',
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
                              children: [0, 5, 10, 15, 30].map((mins) {
                                final sel =
                                    settings.reminderMinutesBefore == mins;
                                final label = mins == 0
                                    ? (isAr ? 'عند الموعد فقط' : 'At start only')
                                    : (isAr ? 'قبل $mins د' : '${mins}m before');
                                return ChoiceChip(
                                  label: Text(label),
                                  selected: sel,
                                  selectedColor: accent.withValues(
                                    alpha: isDark ? 0.3 : 0.22,
                                  ),
                                  onSelected: (_) =>
                                      notifier.setReminderMinutesBefore(mins),
                                );
                              }).toList(),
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
                              ? 'تابع صلاتك القادمة وأنجز مهامك بضغطة زر مباشرة من الشاشة الرئيسية لهاتفك دون الحاجة لفتح التطبيق كل مرة.'
                              : 'Track your next prayer and check off tasks right from your phone Home Screen without opening the app.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.45,
                            color: isDark
                                ? Colors.white60
                                : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Visual Mini Preview of the 4x2 Widget
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: SiyaqColors.accentGold
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'ميقاف',
                                    style: TextStyle(
                                      color: SiyaqColors.accentGold,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: SiyaqColors.accentGold
                                          .withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      isAr
                                          ? '🕌 العصر · 03:40 م'
                                          : '🕌 Asr · 03:40 PM',
                                      style: const TextStyle(
                                        color: Color(0xFFFDE68A),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _previewTaskRow(
                                isAr ? 'قراءة الورد اليومي' : 'Daily Reading',
                                '04:15 PM',
                                done: true,
                              ),
                              const SizedBox(height: 5),
                              _previewTaskRow(
                                isAr ? 'إنهاء المشروع' : 'Finish Project',
                                '05:00 PM',
                                done: false,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: teal,
                            foregroundColor: isDark
                                ? const Color(0xFF0F172A)
                                : Colors.white,
                            minimumSize: const Size(double.infinity, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => _pinWidget('tasks'),
                          icon: const Icon(Icons.view_agenda_rounded, size: 18),
                          label: Text(
                            isAr
                                ? 'إضافة ودجت مهام اليوم والصلاة (4×2)'
                                : 'Add Today Tasks & Prayer Widget (4x2)',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: accent,
                            side: BorderSide(
                                color: accent.withValues(alpha: 0.55)),
                            minimumSize: const Size(double.infinity, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => _pinWidget('compact'),
                          icon: const Icon(Icons.crop_square_rounded, size: 18),
                          label: Text(
                            isAr
                                ? 'إضافة الودجت المصغّر السريع (2×2)'
                                : 'Add Compact Quick-Check Widget (2x2)',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isAr
                              ? 'تلميح: يمكنك أيضاً إضافتهما بالضغط المطوّل على الشاشة الرئيسية ← الأدوات (Widgets) ← ميقاف، وتكبيرهما أو تصغيرهما حسب رغبتك.'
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

  Widget _previewTaskRow(String title, String time, {required bool done}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  done ? '✓ $title' : title,
                  style: TextStyle(
                    color: done ? const Color(0xFF94A3B8) : Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  time,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 26,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: SiyaqColors.accentTeal.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: SiyaqColors.accentTeal.withValues(alpha: 0.6),
              ),
            ),
            child: Text(
              done ? '✓' : '○',
              style: TextStyle(
                color: done ? SiyaqColors.accentTeal : Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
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
