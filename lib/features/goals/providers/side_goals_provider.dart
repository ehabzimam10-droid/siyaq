import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/side_goal_item.dart';
import '../../../core/services/app_analytics_service.dart';

class SideGoalsNotifier extends Notifier<List<SideGoalItem>> {
  static const String _storageKey = 'meeqaf_side_goals_v1';

  @override
  List<SideGoalItem> build() {
    _loadFromStorage();
    return const [];
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      final items = decoded
          .whereType<Map>()
          .map((e) => SideGoalItem.fromJson(Map<String, dynamic>.from(e)))
          .where((g) => g.id.isNotEmpty && g.title.isNotEmpty)
          .toList();
      state = items;
    } catch (_) {}
  }

  Future<void> _persist(List<SideGoalItem> list) async {
    state = list;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(list.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> addGoal({
    required String title,
    String? notes,
    String horizon = 'open',
    String? targetDateIso,
    String priority = 'normal',
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;
    final cleanNotes = (notes ?? '').trim();
    final item = SideGoalItem(
      id: const Uuid().v4(),
      title: cleanTitle.length > 160 ? cleanTitle.substring(0, 160) : cleanTitle,
      notes: cleanNotes.isEmpty
          ? null
          : (cleanNotes.length > 500
              ? cleanNotes.substring(0, 500)
              : cleanNotes),
      horizon: horizon,
      targetDateIso: targetDateIso,
      priority: priority,
      isCompleted: false,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    await _persist([item, ...state]);
    AppAnalyticsService.trackFeatureUsed('side_goals');
  }

  Future<void> updateGoal(SideGoalItem updated) async {
    final list = state.map((g) => g.id == updated.id ? updated : g).toList();
    await _persist(list);
  }

  Future<void> toggleCompleted(String id) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final list = state.map((g) {
      if (g.id != id) return g;
      final nextDone = !g.isCompleted;
      return g.copyWith(
        isCompleted: nextDone,
        completedAt: nextDone ? nowIso : null,
        clearCompletedAt: !nextDone,
      );
    }).toList();
    await _persist(list);
    AppAnalyticsService.trackFeatureUsed('task_done');
  }

  Future<void> deleteGoal(String id) async {
    final list = state.where((g) => g.id != id).toList();
    await _persist(list);
  }

  Future<void> replaceAll(List<SideGoalItem> items) async {
    await _persist(items);
  }
}

final sideGoalsProvider =
    NotifierProvider<SideGoalsNotifier, List<SideGoalItem>>(
  SideGoalsNotifier.new,
);
