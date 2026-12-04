/// Represents a named weekly routine schedule that can be Primary (always fallback,
/// suspending its saved date range) or an additional date-bounded/manual schedule.
class WeeklyScheduleProfile {
  static const String defaultPrimaryId = 'default_weekly';
  static const String migratedRamadanId = 'ramadan_weekly';

  final String id;
  final String name;
  final DateTime? startDate;
  final DateTime? endDate;
  final int priority;
  final bool isPrimary;
  final DateTime createdAt;

  WeeklyScheduleProfile({
    required this.id,
    required this.name,
    this.startDate,
    this.endDate,
    this.priority = 0,
    this.isPrimary = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool get hasDateRange => startDate != null && endDate != null;

  /// Returns true when this non-primary schedule's date range covers [date].
  bool coversDate(DateTime date) {
    if (isPrimary || startDate == null || endDate == null) return false;
    final d = dateOnly(date);
    final s = dateOnly(startDate!);
    final e = dateOnly(endDate!);
    return !d.isBefore(s) && !d.isAfter(e);
  }

  /// Returns true when this schedule's saved date range overlaps `[otherStart, otherEnd]`.
  bool overlapsRange(DateTime otherStart, DateTime otherEnd) {
    if (startDate == null || endDate == null) return false;
    final s1 = dateOnly(startDate!);
    final e1 = dateOnly(endDate!);
    final s2 = dateOnly(otherStart);
    final e2 = dateOnly(otherEnd);
    return !e1.isBefore(s2) && !e2.isBefore(s1);
  }

  WeeklyScheduleProfile copyWith({
    String? id,
    String? name,
    DateTime? startDate,
    DateTime? endDate,
    bool clearDateRange = false,
    int? priority,
    bool? isPrimary,
    DateTime? createdAt,
  }) {
    return WeeklyScheduleProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      startDate: clearDateRange ? null : (startDate ?? this.startDate),
      endDate: clearDateRange ? null : (endDate ?? this.endDate),
      priority: priority ?? this.priority,
      isPrimary: isPrimary ?? this.isPrimary,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'priority': priority,
      'isPrimary': isPrimary,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory WeeklyScheduleProfile.fromJson(Map<String, dynamic> json) {
    return WeeklyScheduleProfile(
      id: (json['id'] ?? defaultPrimaryId).toString(),
      name: (json['name'] ?? 'الجدول الأساسي').toString(),
      startDate: json['startDate'] != null
          ? DateTime.tryParse(json['startDate'].toString())
          : null,
      endDate: json['endDate'] != null
          ? DateTime.tryParse(json['endDate'].toString())
          : null,
      priority: json['priority'] is int
          ? json['priority'] as int
          : int.tryParse('${json['priority']}') ?? 0,
      isPrimary: json['isPrimary'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
