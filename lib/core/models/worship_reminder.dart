class WorshipReminder {
  final String id;
  final String title;
  final int hour;
  final int minute;
  final bool enabled;
  final String iconKey; // 'witr' | 'qiyam' | 'duha' | 'adhkar_morning' | 'adhkar_evening' | 'custom'
  final bool isCustom;

  const WorshipReminder({
    required this.id,
    required this.title,
    required this.hour,
    required this.minute,
    this.enabled = false,
    this.iconKey = 'custom',
    this.isCustom = false,
  });

  WorshipReminder copyWith({
    String? id,
    String? title,
    int? hour,
    int? minute,
    bool? enabled,
    String? iconKey,
    bool? isCustom,
  }) {
    return WorshipReminder(
      id: id ?? this.id,
      title: title ?? this.title,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      enabled: enabled ?? this.enabled,
      iconKey: iconKey ?? this.iconKey,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'hour': hour.clamp(0, 23),
        'minute': minute.clamp(0, 59),
        'enabled': enabled,
        'iconKey': iconKey,
        'isCustom': isCustom,
      };

  factory WorshipReminder.fromJson(Map<String, dynamic> json) {
    return WorshipReminder(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      hour: ((json['hour'] as num?)?.toInt() ?? 23).clamp(0, 23),
      minute: ((json['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      enabled: json['enabled'] == true,
      iconKey: (json['iconKey'] ?? 'custom').toString(),
      isCustom: json['isCustom'] == true,
    );
  }

  static List<WorshipReminder> defaultPresets() => const [
        WorshipReminder(
          id: 'preset_witr',
          title: 'صلاة الوتر',
          hour: 23,
          minute: 0,
          enabled: false,
          iconKey: 'witr',
        ),
        WorshipReminder(
          id: 'preset_qiyam',
          title: 'قيام الليل',
          hour: 3,
          minute: 30,
          enabled: false,
          iconKey: 'qiyam',
        ),
        WorshipReminder(
          id: 'preset_duha',
          title: 'صلاة الضحى',
          hour: 8,
          minute: 30,
          enabled: false,
          iconKey: 'duha',
        ),
        WorshipReminder(
          id: 'preset_adhkar_morning',
          title: 'أذكار الصباح',
          hour: 6,
          minute: 0,
          enabled: false,
          iconKey: 'adhkar_morning',
        ),
        WorshipReminder(
          id: 'preset_adhkar_evening',
          title: 'أذكار المساء',
          hour: 17,
          minute: 0,
          enabled: false,
          iconKey: 'adhkar_evening',
        ),
      ];
}
