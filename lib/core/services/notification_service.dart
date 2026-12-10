import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../../features/settings/providers/settings_provider.dart';
import '../models/prayer_times.dart';
import '../models/special_day_profile.dart';
import '../models/task_item.dart';

/// Top-level background entry point for interactive Android notification actions
/// (Done ✓ / Skip ✕) when the app is closed or backgrounded.
@pragma('vm:entry-point')
Future<void> meeqafNotificationBackgroundHandler(
  NotificationResponse response,
) async {
  await NotificationService.handleActionResponse(response);
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static void Function()? _onCompletionChanged;

  static const String actionCompleteId = 'meeqaf_action_complete';
  static const String actionSkipId = 'meeqaf_action_skip';
  static const String _completionsPrefsKey = 'siyaq_task_completions_v1';

  static bool get isSupportedMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> init({void Function()? onCompletionChanged}) async {
    _onCompletionChanged = onCompletionChanged;
    if (_initialized || !isSupportedMobile) return;
    _initialized = true;

    try {
      tzdata.initializeTimeZones();
      _configureLocalTimeZone();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (resp) async {
          await handleActionResponse(resp);
        },
        onDidReceiveBackgroundNotificationResponse:
            meeqafNotificationBackgroundHandler,
      );
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  static void _configureLocalTimeZone() {
    final offset = DateTime.now().timeZoneOffset;
    try {
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.currentTimeZone.offset == offset) {
          tz.setLocalLocation(loc);
          return;
        }
      }
    } catch (_) {}
    tz.setLocalLocation(tz.UTC);
  }

  static Future<bool> requestPermissions() async {
    if (!isSupportedMobile) return false;
    await init();
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        await androidImpl.requestExactAlarmsPermission();
        return granted ?? true;
      }
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (iosImpl != null) {
        return await iosImpl.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
    } catch (e) {
      debugPrint('requestPermissions error: $e');
    }
    return false;
  }

  /// Generates a deterministic channel ID tied to the user's chosen sound so
  /// Android 8+ immediately honors custom sound changes.
  static String channelIdFor(SiyaqSettings settings) {
    if (settings.notificationSoundMode == 'silent') {
      return 'meeqaf_alerts_silent_v1';
    }
    if (settings.notificationSoundMode == 'custom' &&
        settings.customSoundUri != null &&
        settings.customSoundUri!.isNotEmpty) {
      final hash = settings.customSoundUri!.hashCode.abs() % 99999;
      return 'meeqaf_alerts_custom_$hash';
    }
    return 'meeqaf_alerts_default_v1';
  }

  /// Generates a dedicated Android channel ID for Prayer Adhan notifications
  /// so Adhan audio plays exclusively for prayers without affecting normal tasks.
  static String prayerChannelIdFor(SiyaqSettings settings) {
    if (settings.prayerSoundMode == 'same') {
      return channelIdFor(settings);
    }
    if (settings.prayerSoundMode == 'adhan_classic') {
      return 'meeqaf_prayer_adhan_classic_v1';
    }
    if (settings.prayerSoundMode == 'adhan_melodic') {
      return 'meeqaf_prayer_adhan_melodic_v1';
    }
    if (settings.prayerSoundMode == 'custom' &&
        settings.customPrayerSoundUri != null &&
        settings.customPrayerSoundUri!.isNotEmpty) {
      final hash = settings.customPrayerSoundUri!.hashCode.abs() % 99999;
      return 'meeqaf_prayer_custom_$hash';
    }
    return 'meeqaf_prayer_adhan_classic_v1';
  }

  static AndroidNotificationDetails _androidDetails({
    required SiyaqSettings settings,
    required bool isArabic,
    bool isPrayerAdhan = false,
    List<AndroidNotificationAction>? actions,
  }) {
    if (isPrayerAdhan && settings.prayerSoundMode != 'same') {
      AndroidNotificationSound? prayerSound;
      if (settings.prayerSoundMode == 'adhan_classic') {
        prayerSound = const RawResourceAndroidNotificationSound('adhan_classic');
      } else if (settings.prayerSoundMode == 'adhan_melodic') {
        prayerSound = const RawResourceAndroidNotificationSound('adhan_melodic');
      } else if (settings.prayerSoundMode == 'custom' &&
          settings.customPrayerSoundUri != null &&
          settings.customPrayerSoundUri!.isNotEmpty) {
        prayerSound =
            UriAndroidNotificationSound(settings.customPrayerSoundUri!);
      }
      return AndroidNotificationDetails(
        prayerChannelIdFor(settings),
        isArabic ? 'أذان ومواقيت الصلاة' : 'Prayer Adhan Alerts',
        channelDescription: isArabic
            ? 'تنبيهات الأذان وأوقات الصلوات الخمس'
            : 'Adhan and daily prayer time alerts',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: prayerSound,
        enableVibration: true,
        actions: actions,
      );
    }

    final isSilent = settings.notificationSoundMode == 'silent';
    final isCustom = settings.notificationSoundMode == 'custom' &&
        settings.customSoundUri != null &&
        settings.customSoundUri!.isNotEmpty;

    return AndroidNotificationDetails(
      channelIdFor(settings),
      isArabic ? 'تنبيهات ميقاف والمهام' : 'Meeqaf Tasks & Prayers',
      channelDescription: isArabic
          ? 'تذكير بمواقيت الصلاة وبداية ونهاية المهام اليومية'
          : 'Reminders for prayer times and daily tasks',
      importance: isSilent ? Importance.low : Importance.high,
      priority: isSilent ? Priority.low : Priority.high,
      playSound: !isSilent,
      sound: isCustom ? UriAndroidNotificationSound(settings.customSoundUri!) : null,
      enableVibration: !isSilent,
      actions: actions,
    );
  }

  /// Sends an immediate interactive test notification so the user can preview
  /// their chosen sound and quick Done / Skip action buttons.
  static Future<void> sendTestNotification({
    required SiyaqSettings settings,
    required bool isArabic,
  }) async {
    if (!isSupportedMobile) return;
    await init();
    await requestPermissions();

    final details = NotificationDetails(
      android: _androidDetails(
        settings: settings,
        isArabic: isArabic,
        actions: [
          AndroidNotificationAction(
            actionCompleteId,
            isArabic ? 'تم الإنجاز ✓' : 'Done ✓',
            showsUserInterface: false,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            actionSkipId,
            isArabic ? 'لم تُنجز ✕' : 'Not done ✕',
            showsUserInterface: false,
            cancelNotification: true,
          ),
        ],
      ),
      iOS: const DarwinNotificationDetails(),
    );

    await _plugin.show(
      id: 999001,
      title: isArabic ? '🔔 تجربة تنبيهات ميقاف' : '🔔 Meeqaf Notification Test',
      body: isArabic
          ? 'هذا مثال لتنبيه المهام — يمكنك تأكيد الإنجاز مباشرة من الأزرار بالأسفل.'
          : 'Sample task reminder — you can mark Done or Skip directly below.',
      notificationDetails: details,
      payload: jsonEncode({'type': 'test'}),
    );
  }

  /// Handles Done ✓ / Skip ✕ action taps from Android notifications.
  static Future<void> handleActionResponse(
    NotificationResponse response,
  ) async {
    final actionId = response.actionId;
    if (actionId != actionCompleteId && actionId != actionSkipId) return;
    if (response.payload == null || response.payload!.isEmpty) return;

    try {
      final map = jsonDecode(response.payload!) as Map<String, dynamic>;
      final taskId = (map['taskId'] ?? '').toString();
      final dateKey = (map['dateKey'] ?? '').toString();
      if (taskId.isEmpty || dateKey.isEmpty) return;

      final status = actionId == actionCompleteId ? 'completed' : 'skipped';
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_completionsPrefsKey);
      final Map<String, dynamic> decoded =
          raw != null && raw.isNotEmpty ? jsonDecode(raw) : <String, dynamic>{};

      final dayBucket = Map<String, dynamic>.from(
        (decoded[dateKey] is Map) ? decoded[dateKey] as Map : const {},
      );
      dayBucket[taskId] = status;
      decoded[dateKey] = dayBucket;
      await prefs.setString(_completionsPrefsKey, jsonEncode(decoded));

      _onCompletionChanged?.call();
    } catch (e) {
      debugPrint('handleActionResponse error: $e');
    }
  }

  /// Schedules upcoming notifications for today and tomorrow cleanly.
  static Future<int> syncScheduleNotifications({
    required SiyaqSettings settings,
    required DateTime today,
    required PrayerTimes todayPrayers,
    required List<TaskItem> todayTasks,
    DateTime? tomorrow,
    PrayerTimes? tomorrowPrayers,
    List<TaskItem> tomorrowTasks = const [],
    required String Function(TaskItem, DateTime) statusResolver,
  }) async {
    if (!isSupportedMobile) return 0;
    await init();

    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {}

    if (!settings.notificationsEnabled) return 0;

    final now = DateTime.now();
    final isAr = settings.languageCode != 'en';
    int scheduledCount = 0;
    int nextId = 1000;

    final dayEntries = <(DateTime, PrayerTimes?, List<TaskItem>)>[
      (today, todayPrayers, todayTasks),
      if (tomorrow != null) (tomorrow, tomorrowPrayers, tomorrowTasks),
    ];

    bool isInsideSleep(DateTime moment, List<TaskItem> dayTasks) {
      if (!settings.respectSleepQuietHours) return false;
      for (final t in dayTasks) {
        if (!t.isSleepTime) continue;
        if (!moment.isBefore(t.startTime) && moment.isBefore(t.endTime)) {
          return true;
        }
      }
      return false;
    }

    Future<void> scheduleOne({
      required DateTime when,
      required String title,
      required String body,
      bool isPrayerAdhan = false,
      String? payload,
      List<AndroidNotificationAction>? actions,
    }) async {
      if (!when.isAfter(now.add(const Duration(seconds: 5)))) return;
      if (scheduledCount >= 55) return; // Keep well inside Android AlarmManager limits
      try {
        final tzWhen = tz.TZDateTime.from(when, tz.local);
        final details = NotificationDetails(
          android: _androidDetails(
            settings: settings,
            isArabic: isAr,
            isPrayerAdhan: isPrayerAdhan,
            actions: actions,
          ),
          iOS: const DarwinNotificationDetails(),
        );
        await _plugin.zonedSchedule(
          id: nextId++,
          title: title,
          body: body,
          scheduledDate: tzWhen,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
        );
        scheduledCount++;
      } catch (e) {
        debugPrint('zonedSchedule skipped: $e');
      }
    }

    final offsets = settings.reminderOffsetsMinutes
        .where((m) => m >= 1 && m <= 120)
        .toSet()
        .toList()
      ..sort();

    final pendingQueue = <({
      DateTime when,
      String title,
      String body,
      bool isPrayerAdhan,
      String? payload,
      List<AndroidNotificationAction>? actions,
    })>[];

    void enqueue({
      required DateTime when,
      required String title,
      required String body,
      bool isPrayerAdhan = false,
      String? payload,
      List<AndroidNotificationAction>? actions,
    }) {
      if (!when.isAfter(now.add(const Duration(seconds: 5)))) return;
      pendingQueue.add((
        when: when,
        title: title,
        body: body,
        isPrayerAdhan: isPrayerAdhan,
        payload: payload,
        actions: actions,
      ));
    }

    for (final (dayDate, prayers, tasks) in dayEntries) {
      final dateKey = SpecialDayProfile.dateKey(dayDate);

      // 1. Prayer time reminders (actual / configured / both + Adhan sound channel)
      if (settings.prayerNotificationsEnabled && prayers != null) {
        final timingMode = settings.prayerAlertTimingMode;
        final slots = [
          ('الفجر', 'Fajr', prayers.fajr),
          ('الظهر', 'Dhuhr', prayers.dhuhr),
          ('العصر', 'Asr', prayers.asr),
          ('المغرب', 'Maghrib', prayers.maghrib),
          ('العشاء', 'Isha', prayers.isha),
        ];
        for (final (arName, enName, actualTime) in slots) {
          final pName = isAr ? arName : enName;
          final cfg = settings.prayerConfigs[enName] ??
              settings.prayerConfigs[enName.toLowerCase()];
          final offsetMin = cfg?.minutesOffsetFromAdhan ?? 0;
          final configuredTime = actualTime.add(Duration(minutes: offsetMin));

          final primaryTime =
              timingMode == 'configured' ? configuredTime : actualTime;
          final primaryStr =
              DateFormat('hh:mm a', isAr ? 'ar' : 'en').format(primaryTime);

          for (final mins in offsets) {
            final preTime = primaryTime.subtract(Duration(minutes: mins));
            enqueue(
              when: preTime,
              title: isAr
                  ? '🕌 اقتربت صلاة $pName'
                  : '🕌 $pName prayer approaching',
              body: isAr
                  ? 'باقي $mins دقيقة على موعد الصلاة ($primaryStr)'
                  : '$mins min until prayer ($primaryStr)',
            );
          }

          if (timingMode == 'actual' || timingMode == 'both') {
            final actualStr =
                DateFormat('hh:mm a', isAr ? 'ar' : 'en').format(actualTime);
            enqueue(
              when: actualTime,
              isPrayerAdhan: true,
              title: isAr ? '🕌 حان وقت صلاة $pName' : '🕌 Time for $pName prayer',
              body: isAr
                  ? 'أذان $pName الآن ($actualStr) — تقبّل الله طاعتك'
                  : '$pName Adhan is now ($actualStr)',
            );
          }

          if (timingMode == 'configured' ||
              (timingMode == 'both' && offsetMin != 0)) {
            final cfgStr =
                DateFormat('hh:mm a', isAr ? 'ar' : 'en').format(configuredTime);
            enqueue(
              when: configuredTime,
              isPrayerAdhan: timingMode == 'configured',
              title: isAr
                  ? '🕌 موعد صلاة $pName المخصّص'
                  : '🕌 Scheduled $pName Prayer',
              body: isAr
                  ? 'بداية وقت صلاة $pName المحدد ($cfgStr) — تقبّل الله طاعتك'
                  : 'Your scheduled $pName prayer time ($cfgStr)',
            );
          }
        }
      }

      // 1b. Extra Worship Reminders (Witr, Qiyam al-Layl, Duha, Adhkar, custom)
      for (final w in settings.extraWorshipReminders) {
        if (!w.enabled) continue;
        final wTime = DateTime(
          dayDate.year,
          dayDate.month,
          dayDate.day,
          w.hour,
          w.minute,
        );
        final wStr = DateFormat('hh:mm a', isAr ? 'ar' : 'en').format(wTime);
        enqueue(
          when: wTime,
          title: '🌙 ${w.title}',
          body: isAr
              ? 'تذكير عبادة: حان وقت ${w.title} ($wStr) — بارك الله في وقتك'
              : 'Worship reminder: Time for ${w.title} ($wStr)',
        );
      }

      // 2. User task pre-reminders (multi-offset), start, and interactive end confirmation
      final userTasks = tasks
          .where((t) =>
              t.taskType != 'free_time' &&
              t.taskType != 'prayer_block' &&
              !t.isSleepTime)
          .toList();

      for (final task in userTasks) {
        final status = statusResolver(task, dayDate);
        if (status == 'completed' || status == 'skipped') continue;

        final completionKey = (task.originalTaskId ?? task.id)
            .replaceFirst(RegExp(r'_p[12]$'), '');
        final startStr =
            DateFormat('hh:mm a', isAr ? 'ar' : 'en').format(task.startTime);

        if (settings.taskStartNotificationsEnabled) {
          for (final mins in offsets) {
            final preTime = task.startTime.subtract(Duration(minutes: mins));
            if (!isInsideSleep(preTime, tasks)) {
              enqueue(
                when: preTime,
                title: isAr
                    ? '⏰ تذكير: ${task.title}'
                    : '⏰ Upcoming: ${task.title}',
                body: isAr
                    ? 'تبدأ بعد $mins دقيقة ($startStr)'
                    : 'Starts in $mins min ($startStr)',
              );
            }
          }

          if (!isInsideSleep(task.startTime, tasks)) {
            enqueue(
              when: task.startTime,
              title: isAr ? '▶️ وقت مهمة: ${task.title}' : '▶️ Start: ${task.title}',
              body: isAr
                  ? 'حان موعد البدء الآن — بالتوفيق!'
                  : 'Time to begin — you got this!',
            );
          }
        }

        if (settings.taskEndConfirmationEnabled &&
            !isInsideSleep(task.endTime, tasks)) {
          enqueue(
            when: task.endTime,
            title: isAr
                ? '✅ هل أنهيت «${task.title}»؟'
                : '✅ Did you finish "${task.title}"?',
            body: isAr
                ? 'أكّد الإنجاز مباشرة من الأزرار بالأسفل دون فتح التطبيق.'
                : 'Confirm completion right from the buttons below.',
            payload: jsonEncode({
              'type': 'task_confirm',
              'taskId': completionKey,
              'dateKey': dateKey,
            }),
            actions: [
              AndroidNotificationAction(
                actionCompleteId,
                isArabicAction(isAr, done: true),
                showsUserInterface: false,
                cancelNotification: true,
              ),
              AndroidNotificationAction(
                actionSkipId,
                isArabicAction(isAr, done: false),
                showsUserInterface: false,
                cancelNotification: true,
              ),
            ],
          );
        }
      }
    }

    // Sort chronologically so the nearest upcoming alerts always fit Android's alarm budget
    pendingQueue.sort((a, b) => a.when.compareTo(b.when));
    for (final item in pendingQueue.take(55)) {
      await scheduleOne(
        when: item.when,
        title: item.title,
        body: item.body,
        isPrayerAdhan: item.isPrayerAdhan,
        payload: item.payload,
        actions: item.actions,
      );
    }

    return scheduledCount;
  }

  static String isArabicAction(bool isAr, {required bool done}) {
    if (done) return isAr ? 'تم الإنجاز ✓' : 'Done ✓';
    return isAr ? 'لم تُنجز ✕' : 'Not done ✕';
  }
}
