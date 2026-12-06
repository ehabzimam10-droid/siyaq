import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HijriDate {
  final int year;
  final int month; // 1..12
  final int day; // 1..30

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  static const List<String> monthNamesAr = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static const List<String> monthNamesEn = [
    'Muharram',
    'Safar',
    'Rabi I',
    'Rabi II',
    'Jumada I',
    'Jumada II',
    'Rajab',
    'Shaban',
    'Ramadan',
    'Shawwal',
    'Dhul Qadah',
    'Dhul Hijjah',
  ];

  String monthName({required bool isArabic}) {
    final idx = (month - 1).clamp(0, 11);
    return isArabic ? monthNamesAr[idx] : monthNamesEn[idx];
  }

  String formatLong({required bool isArabic}) {
    return isArabic
        ? '$day ${monthName(isArabic: true)} $year هـ'
        : '$day ${monthName(isArabic: false)} $year AH';
  }

  String formatShort({required bool isArabic}) {
    return isArabic
        ? '$day ${monthName(isArabic: true)}'
        : '$day ${monthName(isArabic: false)}';
  }
}

/// Smart Hijri & Gregorian calendar engine.
/// Works 100% offline via Julian Day / Kuwaiti-astronomical calculation and
/// auto-calibrates against official Umm al-Qura Hijri dates returned by AlAdhan.
class HijriCalendarService {
  static const String _autoDeltaPrefsKey = 'hijri_auto_umm_alqura_delta_v1';
  static int _cachedAutoDelta = 0;
  static bool _loadedAutoDelta = false;

  static Future<void> loadCalibration() async {
    if (_loadedAutoDelta) return;
    _loadedAutoDelta = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedAutoDelta = (prefs.getInt(_autoDeltaPrefsKey) ?? 0).clamp(-2, 2);
    } catch (_) {}
  }

  static int get autoCalibrationDelta => _cachedAutoDelta;

  /// Records live Hijri calibration from AlAdhan Umm al-Qura response
  /// (`data.date.hijri`) so lunar 29/30-day shifts self-correct automatically.
  static Future<void> calibrateFromAlAdhanJson(
    DateTime gregorianDate,
    Map<String, dynamic> apiJson,
  ) async {
    try {
      final hijri = apiJson['data']?['date']?['hijri'];
      if (hijri is! Map) return;
      final apiDay = int.tryParse('${hijri['day']}');
      final apiMonth = int.tryParse('${hijri['month']?['number']}');
      final apiYear = int.tryParse('${hijri['year']}');
      if (apiDay == null || apiMonth == null || apiYear == null) return;

      final apiJdn = _hijriToJdn(apiYear, apiMonth, apiDay);
      final localBase = _gregorianToHijriRaw(gregorianDate);
      final localJdn = _hijriToJdn(localBase.year, localBase.month, localBase.day);
      final diff = (apiJdn - localJdn).clamp(-2, 2);
      if (diff != _cachedAutoDelta) {
        _cachedAutoDelta = diff;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_autoDeltaPrefsKey, diff);
      }
    } catch (_) {}
  }

  /// Converts a Gregorian [DateTime] to [HijriDate], applying automatic
  /// Umm al-Qura calibration (when [autoAdjust] is true) plus any manual offset.
  static HijriDate fromGregorian(
    DateTime date, {
    int manualOffsetDays = 0,
    bool autoAdjust = true,
  }) {
    final totalOffset =
        (autoAdjust ? _cachedAutoDelta : 0) + manualOffsetDays.clamp(-2, 2);
    final shifted = DateTime(date.year, date.month, date.day)
        .add(Duration(days: totalOffset));
    return _gregorianToHijriRaw(shifted);
  }

  /// Formats [date] according to user's `calendarType` ('gregorian' | 'hijri' | 'both').
  static String formatDate(
    DateTime date, {
    required String calendarType,
    required bool isArabic,
    int hijriOffsetDays = 0,
    bool hijriAutoAdjust = true,
    bool includeWeekday = true,
    bool compact = false,
  }) {
    final localeTag = isArabic ? 'ar' : 'en';
    final weekdayStr =
        includeWeekday ? '${DateFormat('EEEE', localeTag).format(date)}، ' : '';
    final gregStr = compact
        ? DateFormat('d MMM', localeTag).format(date)
        : DateFormat('d MMMM yyyy', localeTag).format(date);
    final hijri = fromGregorian(
      date,
      manualOffsetDays: hijriOffsetDays,
      autoAdjust: hijriAutoAdjust,
    );
    final hijriStr = compact
        ? hijri.formatShort(isArabic: isArabic)
        : hijri.formatLong(isArabic: isArabic);

    switch (calendarType) {
      case 'hijri':
        return '$weekdayStr$hijriStr';
      case 'both':
        return '$weekdayStr$hijriStr · $gregStr';
      case 'gregorian':
      default:
        return '$weekdayStr$gregStr';
    }
  }

  static String formatShortNumericOrHijri(
    DateTime date, {
    required String calendarType,
    required bool isArabic,
    int hijriOffsetDays = 0,
    bool hijriAutoAdjust = true,
  }) {
    final greg = DateFormat('yyyy/MM/dd').format(date);
    final hijri = fromGregorian(
      date,
      manualOffsetDays: hijriOffsetDays,
      autoAdjust: hijriAutoAdjust,
    );
    final hShort = '${hijri.day} ${hijri.monthName(isArabic: isArabic)}';
    switch (calendarType) {
      case 'hijri':
        return '$hShort ${hijri.year}';
      case 'both':
        return '$hShort · $greg';
      case 'gregorian':
      default:
        return greg;
    }
  }

  /// Standard Fliegel–Van Flandern Gregorian -> Julian Day Number.
  static int _gregorianToJdn(int year, int month, int day) {
    final a = (14 - month) ~/ 12;
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        ((153 * m + 2) ~/ 5) +
        365 * y +
        (y ~/ 4) -
        (y ~/ 100) +
        (y ~/ 400) -
        32045;
  }

  /// Civil Islamic / Kuwaiti algorithm matching standard Umm al-Qura within ±1 day
  /// (and auto-calibrated to exact 0-day error when online via AlAdhan).
  static HijriDate _gregorianToHijriRaw(DateTime date) {
    final jd = _gregorianToJdn(date.year, date.month, date.day);
    int l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final month = (24 * l) ~/ 709;
    final day = l - (709 * month) ~/ 24;
    final year = 30 * n + j - 30;
    return HijriDate(year: year, month: month, day: day);
  }

  static int _hijriToJdn(int year, int month, int day) {
    return ((11 * year + 3) ~/ 30) +
        354 * year +
        30 * month -
        ((month - 1) ~/ 2) +
        day +
        1948440 -
        385;
  }
}
