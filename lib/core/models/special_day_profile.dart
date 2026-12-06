import 'package:intl/intl.dart';
import '../services/hijri_calendar_service.dart';

/// Represents a named Special Day schedule that overrides the active weekly
/// routine on one or more scattered dates and/or recurring monthly/yearly dates
/// (Gregorian or Hijri).
class SpecialDayProfile {
  final String id;
  final String name;
  final List<String> dates; // ISO 'YYYY-MM-DD' scattered dates
  /// 'none' | 'monthly_gregorian' | 'monthly_hijri' | 'yearly_gregorian' | 'yearly_hijri'
  final String recurrenceType;
  final List<int> recurrenceDays; // e.g. [4] or [13, 14, 15]
  final int? recurrenceMonth; // 1..12 for yearly recurrence
  final int priority;
  final bool isEnabled;
  final DateTime createdAt;

  SpecialDayProfile({
    required this.id,
    required this.name,
    this.dates = const [],
    this.recurrenceType = 'none',
    this.recurrenceDays = const [],
    this.recurrenceMonth,
    this.priority = 0,
    this.isEnabled = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool matchesDate(
    DateTime date, {
    int hijriOffsetDays = 0,
    bool hijriAutoAdjust = true,
  }) {
    if (!isEnabled) return false;

    final key = dateKey(date);
    if (dates.contains(key)) return true;

    if (recurrenceType == 'none' || recurrenceDays.isEmpty) return false;

    switch (recurrenceType) {
      case 'monthly_gregorian':
        return recurrenceDays.contains(date.day);
      case 'yearly_gregorian':
        return (recurrenceMonth == null || recurrenceMonth == date.month) &&
            recurrenceDays.contains(date.day);
      case 'monthly_hijri':
        final h = HijriCalendarService.fromGregorian(
          date,
          manualOffsetDays: hijriOffsetDays,
          autoAdjust: hijriAutoAdjust,
        );
        return recurrenceDays.contains(h.day);
      case 'yearly_hijri':
        final h = HijriCalendarService.fromGregorian(
          date,
          manualOffsetDays: hijriOffsetDays,
          autoAdjust: hijriAutoAdjust,
        );
        return (recurrenceMonth == null || recurrenceMonth == h.month) &&
            recurrenceDays.contains(h.day);
      default:
        return false;
    }
  }

  String summaryLabel({
    required String calendarType,
    required bool isArabic,
    int hijriOffsetDays = 0,
    bool hijriAutoAdjust = true,
  }) {
    final parts = <String>[];

    if (recurrenceType != 'none' && recurrenceDays.isNotEmpty) {
      final sortedDays = [...recurrenceDays]..sort();
      final daysText = sortedDays.join('، ');
      switch (recurrenceType) {
        case 'monthly_gregorian':
          parts.add(isArabic
              ? 'يوم $daysText من كل شهر ميلادي'
              : 'Day ${sortedDays.join(', ')} every Gregorian month');
          break;
        case 'monthly_hijri':
          parts.add(isArabic
              ? 'يوم $daysText من كل شهر هجري'
              : 'Day ${sortedDays.join(', ')} every Hijri month');
          break;
        case 'yearly_gregorian':
          final mName = recurrenceMonth != null
              ? DateFormat('MMMM', isArabic ? 'ar' : 'en')
                  .format(DateTime(2026, recurrenceMonth!, 1))
              : '';
          parts.add(isArabic
              ? 'سنوياً: $daysText $mName'
              : 'Yearly: ${sortedDays.join(', ')} $mName');
          break;
        case 'yearly_hijri':
          final mIdx = ((recurrenceMonth ?? 1) - 1).clamp(0, 11);
          final mName = isArabic
              ? HijriDate.monthNamesAr[mIdx]
              : HijriDate.monthNamesEn[mIdx];
          parts.add(isArabic
              ? 'سنوياً (هجري): $daysText $mName'
              : 'Yearly (Hijri): ${sortedDays.join(', ')} $mName');
          break;
      }
    }

    if (dates.isNotEmpty) {
      if (dates.length == 1) {
        final parsed = DateTime.tryParse(dates.first);
        if (parsed != null) {
          parts.add(
            HijriCalendarService.formatShortNumericOrHijri(
              parsed,
              calendarType: calendarType,
              isArabic: isArabic,
              hijriOffsetDays: hijriOffsetDays,
              hijriAutoAdjust: hijriAutoAdjust,
            ),
          );
        }
      } else {
        parts.add(isArabic
            ? '${dates.length} تواريخ محددة'
            : '${dates.length} specific dates');
      }
    }

    if (parts.isEmpty) {
      return isArabic ? 'بدون تواريخ محددة بعد' : 'No dates assigned yet';
    }
    return parts.join(' · ');
  }

  SpecialDayProfile copyWith({
    String? id,
    String? name,
    List<String>? dates,
    String? recurrenceType,
    List<int>? recurrenceDays,
    int? recurrenceMonth,
    bool clearRecurrenceMonth = false,
    int? priority,
    bool? isEnabled,
    DateTime? createdAt,
  }) {
    return SpecialDayProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      dates: dates ?? this.dates,
      recurrenceType: recurrenceType ?? this.recurrenceType,
      recurrenceDays: recurrenceDays ?? this.recurrenceDays,
      recurrenceMonth: clearRecurrenceMonth
          ? null
          : (recurrenceMonth ?? this.recurrenceMonth),
      priority: priority ?? this.priority,
      isEnabled: isEnabled ?? this.isEnabled,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dates': dates,
        'recurrenceType': recurrenceType,
        'recurrenceDays': recurrenceDays,
        'recurrenceMonth': recurrenceMonth,
        'priority': priority,
        'isEnabled': isEnabled,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SpecialDayProfile.fromJson(Map<String, dynamic> json) {
    return SpecialDayProfile(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'يوم مميز').toString(),
      dates: (json['dates'] is List)
          ? (json['dates'] as List).map((e) => e.toString()).toList()
          : const [],
      recurrenceType: (json['recurrenceType'] ?? 'none').toString(),
      recurrenceDays: (json['recurrenceDays'] is List)
          ? (json['recurrenceDays'] as List)
              .map((e) => int.tryParse('$e') ?? 0)
              .where((d) => d >= 1 && d <= 31)
              .toList()
          : const [],
      recurrenceMonth: json['recurrenceMonth'] != null
          ? int.tryParse('${json['recurrenceMonth']}')
          : null,
      priority: json['priority'] is int
          ? json['priority'] as int
          : int.tryParse('${json['priority']}') ?? 0,
      isEnabled: json['isEnabled'] != false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
