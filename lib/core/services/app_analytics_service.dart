import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/services/auth_service.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../../features/tours/app_release_registry.dart';
import 'firebase_bootstrap.dart';

/// Summary model used exclusively inside the Creator-only Analytics dashboard.
class CreatorAnalyticsSummary {
  final int totalDevices;
  final int activeToday;
  final int active7Days;
  final int active30Days;
  final int signedInDevices;
  final int guestDevices;
  final int totalOpens;
  final int devicesWithWidgets;
  final int devicesWithSpecialDays;
  final double avgTasksPerDevice;
  final Map<String, int> platforms;
  final Map<String, int> versions;
  final Map<String, int> themes;
  final Map<String, int> languages;
  final Map<String, int> calendars;
  final Map<String, int> featureUsage;
  final int totalApkDownloads;
  final Map<String, int> releaseDownloads;
  final DateTime fetchedAt;

  const CreatorAnalyticsSummary({
    required this.totalDevices,
    required this.activeToday,
    required this.active7Days,
    required this.active30Days,
    required this.signedInDevices,
    required this.guestDevices,
    required this.totalOpens,
    required this.devicesWithWidgets,
    required this.devicesWithSpecialDays,
    required this.avgTasksPerDevice,
    required this.platforms,
    required this.versions,
    required this.themes,
    required this.languages,
    required this.calendars,
    required this.featureUsage,
    required this.totalApkDownloads,
    required this.releaseDownloads,
    required this.fetchedAt,
  });
}

/// Privacy-safe, 3-layer analytics service for Meeqaf:
/// 1) Official Firebase Analytics events (screen views & feature usage)
/// 2) Anonymous device-level Firestore telemetry (/analytics_devices/{deviceId})
/// 3) Creator-only aggregation + live GitHub Releases APK download counter + weekly digest export
class AppAnalyticsService {
  static const String _collection = 'analytics_devices';
  static const String _prefsDeviceIdKey = 'meeqaf_anon_device_id_v1';
  static const String _prefsFirstSeenKey = 'meeqaf_anon_first_seen_v1';
  static const String _prefsOpenCountKey = 'meeqaf_anon_open_count_v1';
  static const String _prefsFeaturesKey = 'meeqaf_anon_features_v1';
  static const String _prefsHasWidgetsKey = 'meeqaf_anon_has_widgets_v1';
  static const String _githubReleasesUrl =
      'https://api.github.com/repos/ehabzimam10-droid/siyaq/releases';

  static bool _sessionRecordedThisLaunch = false;

  static String _currentPlatform() {
    if (kIsWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.linux:
        return 'Linux';
      default:
        return 'Other';
    }
  }

  static Future<String> _getOrCreateDeviceId(SharedPreferences prefs) async {
    final existing = prefs.getString(_prefsDeviceIdKey);
    if (existing != null && existing.length >= 8 && existing.length <= 80) {
      return existing;
    }
    final rng = Random.secure();
    final bytes = List<int>.generate(12, (_) => rng.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final id = 'mq_$hex';
    await prefs.setString(_prefsDeviceIdKey, id);
    return id;
  }

  /// Logs a screen view to Firebase Analytics (safe no-op if unavailable).
  static Future<void> logScreenView(String screenName) async {
    if (!FirebaseBootstrap.isReady) return;
    try {
      await FirebaseAnalytics.instance.logScreenView(screenName: screenName);
    } catch (_) {}
  }

  /// Logs a feature interaction to Firebase Analytics and records it in the
  /// anonymous device feature list so weekly summaries reveal top-used features.
  static Future<void> trackFeatureUsed(
    String featureKey, {
    bool isWidgetPin = false,
  }) async {
    final sanitized = featureKey.trim().toLowerCase();
    if (sanitized.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = (prefs.getStringList(_prefsFeaturesKey) ?? <String>[])
          .toSet()
        ..add(sanitized);
      final capped = existing.take(20).toList();
      await prefs.setStringList(_prefsFeaturesKey, capped);
      if (isWidgetPin) {
        await prefs.setBool(_prefsHasWidgetsKey, true);
      }
    } catch (_) {}

    if (!FirebaseBootstrap.isReady) return;
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: 'meeqaf_feature_used',
        parameters: {'feature': sanitized},
      );
    } catch (_) {}
  }

  /// Records an anonymous, privacy-safe app session snapshot (no emails, no names,
  /// no task text) once per launch.
  static Future<void> recordAppSession({
    required SiyaqSettings settings,
    required int tasksCount,
    required int weeklyProfilesCount,
    required bool hasSpecialDays,
  }) async {
    if (_sessionRecordedThisLaunch) return;
    _sessionRecordedThisLaunch = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final deviceId = await _getOrCreateDeviceId(prefs);
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final firstSeen = prefs.getString(_prefsFirstSeenKey) ?? nowIso;
      if (!prefs.containsKey(_prefsFirstSeenKey)) {
        await prefs.setString(_prefsFirstSeenKey, firstSeen);
      }
      final openCount = ((prefs.getInt(_prefsOpenCountKey) ?? 0) + 1)
          .clamp(1, 1000000);
      await prefs.setInt(_prefsOpenCountKey, openCount);

      final features = (prefs.getStringList(_prefsFeaturesKey) ?? <String>[])
          .take(20)
          .toList();
      final hasWidgets = prefs.getBool(_prefsHasWidgetsKey) ?? false;

      if (!FirebaseBootstrap.isReady) return;

      // 1) Official Firebase Analytics launch event
      try {
        await FirebaseAnalytics.instance.logAppOpen();
      } catch (_) {}

      // 2) Anonymous Firestore device telemetry
      final theme = const {'system', 'light', 'dark'}.contains(settings.themeMode)
          ? settings.themeMode
          : 'system';
      final lang = const {'ar', 'en'}.contains(settings.languageCode)
          ? settings.languageCode
          : 'ar';
      final cal = const {'gregorian', 'hijri', 'both'}
              .contains(settings.calendarType)
          ? settings.calendarType
          : 'both';

      final payload = <String, dynamic>{
        'deviceId': deviceId,
        'platform': _currentPlatform(),
        'appVersion': AppReleaseRegistry.currentVersion,
        'themeMode': theme,
        'languageCode': lang,
        'calendarType': cal,
        'isSignedIn': AuthService.currentUser != null,
        'hasWidgets': hasWidgets,
        'hasSpecialDays': hasSpecialDays,
        'weeklyProfilesCount': weeklyProfilesCount.clamp(0, 100),
        'tasksCount': tasksCount.clamp(0, 5000),
        'activeFeatures': features,
        'openCount': openCount,
        'firstSeenAt': firstSeen,
        'lastActiveAt': nowIso,
      };

      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(deviceId)
          .set(payload);
    } catch (e) {
      debugPrint('AppAnalyticsService.recordAppSession skipped: $e');
    }
  }

  /// Admin-only: aggregates all anonymous device stats + GitHub APK downloads.
  static Future<CreatorAnalyticsSummary> fetchCreatorAnalyticsSummary() async {
    final now = DateTime.now().toUtc();
    int totalDevices = 0;
    int activeToday = 0;
    int active7Days = 0;
    int active30Days = 0;
    int signedInDevices = 0;
    int guestDevices = 0;
    int totalOpens = 0;
    int totalTasksSum = 0;
    int devicesWithWidgets = 0;
    int devicesWithSpecialDays = 0;

    final platforms = <String, int>{};
    final versions = <String, int>{};
    final themes = <String, int>{};
    final languages = <String, int>{};
    final calendars = <String, int>{};
    final featureUsage = <String, int>{};

    if (FirebaseBootstrap.isReady) {
      final snap = await FirebaseFirestore.instance
          .collection(_collection)
          .limit(2000)
          .get();

      totalDevices = snap.docs.length;
      for (final doc in snap.docs) {
        final d = doc.data();
        final lastRaw = d['lastActiveAt'];
        DateTime? lastDt;
        if (lastRaw is Timestamp) {
          lastDt = lastRaw.toDate().toUtc();
        } else if (lastRaw is String) {
          lastDt = DateTime.tryParse(lastRaw)?.toUtc();
        }
        if (lastDt != null) {
          final diff = now.difference(lastDt);
          if (diff.inHours <= 24) activeToday++;
          if (diff.inDays <= 7) active7Days++;
          if (diff.inDays <= 30) active30Days++;
        }

        if (d['isSignedIn'] == true) {
          signedInDevices++;
        } else {
          guestDevices++;
        }

        if (d['hasWidgets'] == true) devicesWithWidgets++;
        if (d['hasSpecialDays'] == true) devicesWithSpecialDays++;

        totalOpens += (d['openCount'] as num?)?.toInt() ?? 1;
        totalTasksSum += (d['tasksCount'] as num?)?.toInt() ?? 0;

        void inc(Map<String, int> m, String? k) {
          if (k == null || k.isEmpty) return;
          m[k] = (m[k] ?? 0) + 1;
        }

        inc(platforms, d['platform']?.toString());
        inc(versions, d['appVersion']?.toString());
        inc(themes, d['themeMode']?.toString());
        inc(languages, d['languageCode']?.toString());
        inc(calendars, d['calendarType']?.toString());

        final feats = d['activeFeatures'];
        if (feats is List) {
          for (final f in feats) {
            inc(featureUsage, f?.toString());
          }
        }
      }
    }

    // Fetch live GitHub Releases APK download counter
    int totalApkDownloads = 0;
    final releaseDownloads = <String, int>{};
    try {
      final resp = await http
          .get(
            Uri.parse(_githubReleasesUrl),
            headers: const {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body);
        if (list is List) {
          for (final rel in list) {
            if (rel is! Map) continue;
            final tag = (rel['tag_name'] ?? '').toString();
            final assets = rel['assets'];
            int relCount = 0;
            if (assets is List) {
              for (final a in assets) {
                if (a is Map) {
                  relCount += (a['download_count'] as num?)?.toInt() ?? 0;
                }
              }
            }
            if (tag.isNotEmpty) {
              releaseDownloads[tag] = relCount;
            }
            totalApkDownloads += relCount;
          }
        }
      }
    } catch (e) {
      debugPrint('GitHub downloads fetch skipped: $e');
    }

    return CreatorAnalyticsSummary(
      totalDevices: totalDevices,
      activeToday: activeToday,
      active7Days: active7Days,
      active30Days: active30Days,
      signedInDevices: signedInDevices,
      guestDevices: guestDevices,
      totalOpens: totalOpens,
      devicesWithWidgets: devicesWithWidgets,
      devicesWithSpecialDays: devicesWithSpecialDays,
      avgTasksPerDevice:
          totalDevices > 0 ? totalTasksSum / totalDevices : 0.0,
      platforms: platforms,
      versions: versions,
      themes: themes,
      languages: languages,
      calendars: calendars,
      featureUsage: featureUsage,
      totalApkDownloads: totalApkDownloads,
      releaseDownloads: releaseDownloads,
      fetchedAt: DateTime.now(),
    );
  }

  /// Human-readable Arabic/English label for tracked feature keys.
  static String featureLabel(String key, {required bool isArabic}) {
    switch (key) {
      case 'weekly_timeline':
        return isArabic ? 'الجدول الأسبوعي' : 'Weekly Schedule';
      case 'special_days':
        return isArabic ? 'الأيام الخاصة والمناسبات' : 'Special Days';
      case 'ai_assistant':
        return isArabic ? 'المساعد الذكي' : 'AI Assistant';
      case 'widgets':
        return isArabic ? 'ودجت الشاشة الرئيسية' : 'Home Widgets';
      case 'notifications':
        return isArabic ? 'إعدادات التنبيهات' : 'Notifications';
      case 'add_task':
        return isArabic ? 'إضافة مهام جديدة' : 'Add Tasks';
      case 'task_done':
        return isArabic ? 'إنجاز المهام' : 'Task Check-offs';
      case 'cloud_sync':
        return isArabic ? 'المزامنة السحابية' : 'Cloud Sync';
      case 'side_goals':
        return isArabic ? 'الأهداف والمهام المرنة' : 'Flexible Goals';
      default:
        return key;
    }
  }

  /// Generates a clean Markdown summary ready to paste into Meeqaf Analytics Log
  /// in Google Drive or share with Gemini for weekly trend analysis.
  static String buildWeeklyAnalyticsDigest(CreatorAnalyticsSummary s) {
    final buf = StringBuffer();
    final dateStr =
        '${s.fetchedAt.year}-${s.fetchedAt.month.toString().padLeft(2, '0')}-${s.fetchedAt.day.toString().padLeft(2, '0')}';
    buf.writeln('=== لقطة إحصائيات ميقاف ($dateStr) ===');
    buf.writeln('- إجمالي الأجهزة المسجّلة: ${s.totalDevices}');
    buf.writeln('- النشطون اليوم (24 ساعة): ${s.activeToday}');
    buf.writeln('- النشطون خلال 7 أيام: ${s.active7Days}');
    buf.writeln('- النشطون خلال 30 يوماً: ${s.active30Days}');
    buf.writeln('- بحساب مسجّل: ${s.signedInDevices} | كضيف: ${s.guestDevices}');
    buf.writeln('- إجمالي مرات فتح التطبيق: ${s.totalOpens}');
    buf.writeln(
        '- متوسط المهام لكل مستخدم: ${s.avgTasksPerDevice.toStringAsFixed(1)}');
    buf.writeln('- مستخدمو الأيام الخاصة: ${s.devicesWithSpecialDays}');
    buf.writeln('- مستخدمو ودجت الشاشة الرئيسية: ${s.devicesWithWidgets}');
    buf.writeln('- إجمالي تحميلات تطبيق الأندرويد: ${s.totalApkDownloads}');
    if (s.platforms.isNotEmpty) {
      buf.writeln(
          '- المنصات: ${s.platforms.entries.map((e) => '${e.key} (${e.value})').join('، ')}');
    }
    if (s.versions.isNotEmpty) {
      buf.writeln(
          '- الإصدارات: ${s.versions.entries.map((e) => 'v${e.key} (${e.value})').join('، ')}');
    }
    if (s.featureUsage.isNotEmpty) {
      final sorted = s.featureUsage.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      buf.writeln(
          '- أكثر الميزات استخداماً: ${sorted.map((e) => '${featureLabel(e.key, isArabic: true)} (${e.value})').join('، ')}');
    }
    if (s.releaseDownloads.isNotEmpty) {
      final topRel = s.releaseDownloads.entries.take(5);
      buf.writeln(
          '- تحميلات أحدث الإصدارات: ${topRel.map((e) => '${e.key}: ${e.value}').join(' | ')}');
    }
    return buf.toString().trim();
  }
}
