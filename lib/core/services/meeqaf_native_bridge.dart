import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/prayer_times.dart';
import '../models/special_day_profile.dart';
import '../models/task_item.dart';
import 'hijri_calendar_service.dart';

class PickedNotificationSound {
  final String uri;
  final String name;

  const PickedNotificationSound({required this.uri, required this.name});
}

/// Bridges Flutter with native Android capabilities:
/// - System ringtone picker & device audio file picker
/// - Audio preview playback
/// - Native Android Home Screen Widgets data push & 1-tap widget pinning
class MeeqafNativeBridge {
  static const MethodChannel _channel =
      MethodChannel('com.siyaq.siyaq/meeqaf_native');
  static const String widgetSnapshotPrefsKey = 'meeqaf_widget_data_v1';

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<PickedNotificationSound?> pickSystemNotificationSound({
    String? currentUri,
  }) async {
    if (!isAndroid) return null;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'pickSystemSound',
        {'currentUri': currentUri},
      );
      if (res == null) return null;
      final uri = (res['uri'] ?? '').toString();
      final name = (res['name'] ?? '').toString();
      if (uri.isEmpty) return null;
      return PickedNotificationSound(
        uri: uri,
        name: name.isEmpty ? 'نغمة النظام' : name,
      );
    } catch (e) {
      debugPrint('pickSystemNotificationSound error: $e');
      return null;
    }
  }

  static Future<PickedNotificationSound?> pickDeviceAudioFile() async {
    if (!isAndroid) return null;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'pickAudioFile',
      );
      if (res == null) return null;
      final uri = (res['uri'] ?? '').toString();
      final name = (res['name'] ?? '').toString();
      if (uri.isEmpty) return null;
      return PickedNotificationSound(
        uri: uri,
        name: name.isEmpty ? 'صوت من الجهاز' : name,
      );
    } catch (e) {
      debugPrint('pickDeviceAudioFile error: $e');
      return null;
    }
  }

  static Future<void> previewSound(String? uri) async {
    if (!isAndroid) return;
    try {
      await _channel.invokeMethod('previewSound', {'uri': uri});
    } catch (e) {
      debugPrint('previewSound error: $e');
    }
  }

  static Future<void> previewRawSound(String rawName) async {
    if (!isAndroid || rawName.isEmpty) return;
    try {
      await _channel.invokeMethod('previewRawSound', {'rawName': rawName});
    } catch (e) {
      debugPrint('previewRawSound error: $e');
    }
  }

  /// Requests Android 8+ launcher to pin either `'tasks'` (4x2) or `'compact'` (2x2) widget.
  static Future<bool> requestPinHomeWidget(String widgetType) async {
    if (!isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>(
        'requestPinWidget',
        {'widgetType': widgetType},
      );
      return res == true;
    } catch (e) {
      debugPrint('requestPinHomeWidget error: $e');
      return false;
    }
  }

  /// Writes today's live prayer & task snapshot into SharedPreferences and asks
  /// native Android AppWidgetProviders to redraw immediately.
  static Future<void> pushHomeWidgetSnapshot({
    required DateTime today,
    required PrayerTimes prayers,
    required List<TaskItem> adjustedTasks,
    required String Function(TaskItem, DateTime) statusResolver,
    required String calendarType,
    required bool isArabic,
    required int hijriOffsetDays,
    required bool hijriAutoAdjust,
  }) async {
    try {
      final now = DateTime.now();
      final dateKey = SpecialDayProfile.dateKey(today);
      final nextPrayer = prayers.getNextPrayer(now);
      final nextPrayerName = _localizePrayer(
        (nextPrayer['name'] ?? '').toString(),
        isArabic: isArabic,
      );
      final nextPrayerTime = nextPrayer['time'] as DateTime;
      final nextPrayerTimeStr =
          DateFormat('hh:mm a', isArabic ? 'ar' : 'en').format(nextPrayerTime);

      final dateLabel = HijriCalendarService.formatDate(
        today,
        calendarType: calendarType,
        isArabic: isArabic,
        hijriOffsetDays: hijriOffsetDays,
        hijriAutoAdjust: hijriAutoAdjust,
        includeWeekday: true,
        compact: true,
      );

      final realTasks = adjustedTasks
          .where((t) =>
              t.taskType != 'free_time' &&
              t.taskType != 'prayer_block' &&
              !t.isSleepTime)
          .toList();

      int completedCount = 0;
      int overdueCount = 0;
      for (final t in realTasks) {
        final st = statusResolver(t, today);
        if (st == 'completed') {
          completedCount++;
        } else if (st == 'pending' && t.endTime.isBefore(now)) {
          overdueCount++;
        }
      }

      // Prioritize: active/overdue pending tasks first, then upcoming pending, then completed
      final sorted = [...realTasks]..sort((a, b) {
          final sa = statusResolver(a, today);
          final sb = statusResolver(b, today);
          int rank(TaskItem t, String s) {
            if (s == 'pending' &&
                !t.startTime.isAfter(now) &&
                t.endTime.isAfter(now)) {
              return 0; // In progress now
            }
            if (s == 'pending' && t.endTime.isBefore(now)) {
              return 1; // Overdue waiting for confirmation
            }
            if (s == 'pending') return 2; // Upcoming
            if (s == 'completed') return 3;
            return 4; // Skipped
          }

          final cmp = rank(a, sa).compareTo(rank(b, sb));
          return cmp != 0 ? cmp : a.startTime.compareTo(b.startTime);
        });

      final widgetTasks = sorted.take(6).map((t) {
        final status = statusResolver(t, today);
        final completionKey = (t.originalTaskId ?? t.id)
            .replaceFirst(RegExp(r'_p[12]$'), '');
        final timeStr =
            '${DateFormat('hh:mm a').format(t.startTime)} - ${DateFormat('hh:mm a').format(t.endTime)}';
        return {
          'id': completionKey,
          'title': t.title,
          'time': timeStr,
          'status': status,
          'isOverdue': status == 'pending' && t.endTime.isBefore(now),
        };
      }).toList();

      final rawNextName = (nextPrayer['name'] ?? '').toString();
      final prayerEntries = [
        ('Fajr', prayers.fajr),
        ('Dhuhr', prayers.dhuhr),
        ('Asr', prayers.asr),
        ('Maghrib', prayers.maghrib),
        ('Isha', prayers.isha),
      ].map((entry) {
        final key = entry.$1;
        final dt = entry.$2;
        final localized = _localizePrayer(key, isArabic: isArabic);
        return {
          'key': key,
          'name': localized,
          'time': DateFormat('h:mm', 'en').format(dt),
          'isNext': rawNextName == key || nextPrayerName == localized,
        };
      }).toList();

      final payload = {
        'dateKey': dateKey,
        'dateLabel': dateLabel,
        'isArabic': isArabic,
        'nextPrayerName': nextPrayerName,
        'nextPrayerTime': nextPrayerTimeStr,
        'prayers': prayerEntries,
        'completedCount': completedCount,
        'overdueCount': overdueCount,
        'totalCount': realTasks.length,
        'tasks': widgetTasks,
        'updatedAt': now.toIso8601String(),
      };

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(widgetSnapshotPrefsKey, jsonEncode(payload));

      if (isAndroid) {
        await _channel.invokeMethod('refreshHomeWidgets');
      }
    } catch (e) {
      debugPrint('pushHomeWidgetSnapshot error: $e');
    }
  }

  static String _localizePrayer(String name, {required bool isArabic}) {
    if (!isArabic) return name;
    switch (name) {
      case 'Fajr':
      case 'الفجر':
        return 'الفجر';
      case 'Sunrise':
      case 'الشروق':
        return 'الشروق';
      case 'Dhuhr':
      case 'الظهر':
        return 'الظهر';
      case 'Asr':
      case 'العصر':
        return 'العصر';
      case 'Maghrib':
      case 'المغرب':
        return 'المغرب';
      case 'Isha':
      case 'العشاء':
        return 'العشاء';
      default:
        return name;
    }
  }
}
