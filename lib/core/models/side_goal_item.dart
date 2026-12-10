class SideGoalItem {
  final String id;
  final String title;
  final String? notes;
  /// 'open' | 'day' | 'week' | 'month' | 'year' | 'custom'
  final String horizon;
  /// Optional YYYY-MM-DD for 'custom' horizon
  final String? targetDateIso;
  /// 'normal' | 'important' | 'urgent'
  final String priority;
  final bool isCompleted;
  final String createdAt;
  final String? completedAt;

  const SideGoalItem({
    required this.id,
    required this.title,
    this.notes,
    this.horizon = 'open',
    this.targetDateIso,
    this.priority = 'normal',
    this.isCompleted = false,
    required this.createdAt,
    this.completedAt,
  });

  SideGoalItem copyWith({
    String? id,
    String? title,
    String? notes,
    bool clearNotes = false,
    String? horizon,
    String? targetDateIso,
    bool clearTargetDate = false,
    String? priority,
    bool? isCompleted,
    String? createdAt,
    String? completedAt,
    bool clearCompletedAt = false,
  }) {
    return SideGoalItem(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: clearNotes ? null : (notes ?? this.notes),
      horizon: horizon ?? this.horizon,
      targetDateIso:
          clearTargetDate ? null : (targetDateIso ?? this.targetDateIso),
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'horizon': horizon,
        'targetDateIso': targetDateIso,
        'priority': priority,
        'isCompleted': isCompleted,
        'createdAt': createdAt,
        'completedAt': completedAt,
      };

  factory SideGoalItem.fromJson(Map<String, dynamic> json) {
    return SideGoalItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      notes: json['notes'] as String?,
      horizon: (json['horizon'] ?? 'open').toString(),
      targetDateIso: json['targetDateIso'] as String?,
      priority: (json['priority'] ?? 'normal').toString(),
      isCompleted: json['isCompleted'] == true,
      createdAt: (json['createdAt'] ?? DateTime.now().toUtc().toIso8601String())
          .toString(),
      completedAt: json['completedAt'] as String?,
    );
  }
}
