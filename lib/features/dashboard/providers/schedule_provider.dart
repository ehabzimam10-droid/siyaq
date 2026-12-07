import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/prayer_times.dart';
import '../../../core/models/task_item.dart';
import '../../../core/models/schedule_template.dart';
import '../../../core/models/special_day_profile.dart';
import '../../../core/models/weekly_schedule_profile.dart';
import '../../../core/services/prayer_service.dart';
import '../../../core/services/schedule_adjuster.dart';
import '../../settings/providers/settings_provider.dart';

// مخزن لتاريخ اليوم المحدد في شاشة العرض
class SelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => DateTime.now();

  void setDate(DateTime date) {
    state = date;
  }
}

final selectedDateProvider = NotifierProvider<SelectedDateNotifier, DateTime>(SelectedDateNotifier.new);

// خدمة مواقيت الصلاة
final prayerServiceProvider = Provider<PrayerService>((ref) => PrayerService());

// مخزن أوقات الصلاة المجلوبة للتاريخ المحدد
final prayerTimesProvider = FutureProvider.family<PrayerTimes, DateTime>((ref, date) async {
  final service = ref.watch(prayerServiceProvider);
  return service.getPrayerTimes(date);
});

// الحالة الخاصة بمدير الجداول
class ScheduleState {
  final List<TaskItem> allTasks; // كل المهام (شاملة الروتينية واليومية)
  final List<ScheduleTemplate> templates; // قوالب الجداول المحفوظة
  final List<WeeklyScheduleProfile> weeklyProfiles;
  final List<SpecialDayProfile> specialDays;
  /// Per-date completion log: {'YYYY-MM-DD': {taskKey: 'completed' | 'skipped'}}
  final Map<String, Map<String, String>> taskCompletions;
  final bool isLoading;

  ScheduleState({
    required this.allTasks,
    required this.templates,
    this.weeklyProfiles = const [],
    this.specialDays = const [],
    this.taskCompletions = const {},
    this.isLoading = false,
  });

  ScheduleState copyWith({
    List<TaskItem>? allTasks,
    List<ScheduleTemplate>? templates,
    List<WeeklyScheduleProfile>? weeklyProfiles,
    List<SpecialDayProfile>? specialDays,
    Map<String, Map<String, String>>? taskCompletions,
    bool? isLoading,
  }) {
    return ScheduleState(
      allTasks: allTasks ?? this.allTasks,
      templates: templates ?? this.templates,
      weeklyProfiles: weeklyProfiles ?? this.weeklyProfiles,
      specialDays: specialDays ?? this.specialDays,
      taskCompletions: taskCompletions ?? this.taskCompletions,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// مدير الجداول والتحكم بالمهام وتعديلها
class ScheduleNotifier extends Notifier<ScheduleState> {
  static const String _tasksPrefsKey = 'siyaq_tasks_v2';
  static const String _templatesPrefsKey = 'siyaq_templates_v2';
  static const String _weeklyProfilesPrefsKey = 'siyaq_weekly_profiles_v1';
  static const String _specialDaysPrefsKey = 'siyaq_special_days_v1';
  static const String _taskCompletionsPrefsKey = 'siyaq_task_completions_v1';

  @override
  ScheduleState build() {
    _loadData();
    return ScheduleState(
      allTasks: [],
      templates: [],
      weeklyProfiles: [
        WeeklyScheduleProfile(
          id: WeeklyScheduleProfile.defaultPrimaryId,
          name: 'الجدول الأساسي',
          isPrimary: true,
          priority: 0,
        ),
      ],
      isLoading: true,
    );
  }

  // تحميل البيانات المخزنة محلياً
  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    
    // تحميل المهام
    final jsonTasks = prefs.getString(_tasksPrefsKey);
    List<TaskItem> tasks = [];
    if (jsonTasks != null) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonTasks);
        tasks = decoded.map((item) => TaskItem.fromJson(item)).toList();
      } catch (e) {
        // خطأ فك التشفير
      }
    }

    // تحميل القوالب
    final jsonTemplates = prefs.getString(_templatesPrefsKey);
    List<ScheduleTemplate> templates = [];
    if (jsonTemplates != null) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonTemplates);
        templates = decoded.map((item) => ScheduleTemplate.fromJson(item)).toList();
      } catch (e) {
        // خطأ فك التشفير
      }
    }

    // تحميل الجداول الأسبوعية المتعددة وترحيل جدول رمضان القديم تلقائياً
    final jsonProfiles = prefs.getString(_weeklyProfilesPrefsKey);
    List<WeeklyScheduleProfile> profiles = [];
    if (jsonProfiles != null) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonProfiles);
        profiles = decoded
            .map((e) => WeeklyScheduleProfile.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {}
    }

    bool migrated = false;
    if (profiles.isEmpty) {
      profiles = [
        WeeklyScheduleProfile(
          id: WeeklyScheduleProfile.defaultPrimaryId,
          name: 'الجدول الأساسي',
          isPrimary: true,
          priority: 0,
        ),
      ];
      migrated = true;
    }

    final hasLegacyRamadan = tasks.any((t) => t.taskType == 'ramadan');
    if (hasLegacyRamadan) {
      final expandedTasks = <TaskItem>[];
      for (final t in tasks) {
        if (t.taskType == 'ramadan') {
          if (t.weekday != null) {
            expandedTasks.add(
              t.copyWith(
                taskType: 'weekly_routine',
                routineId: WeeklyScheduleProfile.migratedRamadanId,
              ),
            );
          } else {
            for (int wd = 1; wd <= 7; wd++) {
              expandedTasks.add(
                t.copyWith(
                  id: '${t.id}_r$wd',
                  taskType: 'weekly_routine',
                  weekday: wd,
                  routineId: WeeklyScheduleProfile.migratedRamadanId,
                ),
              );
            }
          }
        } else {
          expandedTasks.add(t);
        }
      }
      tasks = expandedTasks;
      if (!profiles.any((p) => p.id == WeeklyScheduleProfile.migratedRamadanId)) {
        profiles.add(
          WeeklyScheduleProfile(
            id: WeeklyScheduleProfile.migratedRamadanId,
            name: 'جدول رمضان',
            isPrimary: false,
            priority: profiles.length,
          ),
        );
      }
      migrated = true;
    }

    profiles.sort((a, b) => a.priority.compareTo(b.priority));

    // تحميل الأيام المميزة المطوّرة + ترحيل مهام الأيام المميزة القديمة تلقائياً
    final jsonSpecials = prefs.getString(_specialDaysPrefsKey);
    List<SpecialDayProfile> specialDays = [];
    if (jsonSpecials != null) {
      try {
        final decoded = jsonDecode(jsonSpecials) as List<dynamic>;
        specialDays = decoded
            .map((e) => SpecialDayProfile.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {}
    }

    final legacySpecialTasks = tasks
        .where((t) => t.taskType == 'special_day' && (t.templateId == null || t.templateId!.isEmpty))
        .toList();
    if (legacySpecialTasks.isNotEmpty) {
      final byDateKey = <String, List<TaskItem>>{};
      for (final t in legacySpecialTasks) {
        final key = SpecialDayProfile.dateKey(t.startTime);
        byDateKey.putIfAbsent(key, () => []).add(t);
      }
      final updatedTasks = List<TaskItem>.from(tasks);
      for (final entry in byDateKey.entries) {
        final spId = const Uuid().v4();
        specialDays.add(
          SpecialDayProfile(
            id: spId,
            name: 'يوم مميز (${entry.key})',
            dates: [entry.key],
            priority: specialDays.length,
          ),
        );
        for (final lt in entry.value) {
          final idx = updatedTasks.indexWhere((x) => x.id == lt.id);
          if (idx != -1) {
            updatedTasks[idx] = updatedTasks[idx].copyWith(templateId: spId);
          }
        }
      }
      tasks = updatedTasks;
      migrated = true;
    }
    specialDays.sort((a, b) => a.priority.compareTo(b.priority));

    // تحميل سجل إنجاز المهام لكل تاريخ مستقل
    final jsonComp = prefs.getString(_taskCompletionsPrefsKey);
    final Map<String, Map<String, String>> completions = {};
    if (jsonComp != null) {
      try {
        final decoded = jsonDecode(jsonComp) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          if (entry.value is Map) {
            completions[entry.key] = Map<String, dynamic>.from(entry.value as Map)
                .map((k, v) => MapEntry(k, v.toString()));
          }
        }
      } catch (_) {}
    }

    state = ScheduleState(
      allTasks: tasks,
      templates: templates,
      weeklyProfiles: profiles,
      specialDays: specialDays,
      taskCompletions: completions,
      isLoading: false,
    );

    if (migrated) {
      await _saveTasks();
      await _saveWeeklyProfiles();
      await _saveSpecialDays();
    }
  }

  Future<void> _saveWeeklyProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(state.weeklyProfiles.map((p) => p.toJson()).toList());
    await prefs.setString(_weeklyProfilesPrefsKey, jsonStr);
  }

  Future<void> _saveSpecialDays() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(state.specialDays.map((p) => p.toJson()).toList());
    await prefs.setString(_specialDaysPrefsKey, jsonStr);
  }

  Future<void> _saveTaskCompletions() async {
    final prefs = await SharedPreferences.getInstance();
    // Cap to most recent 180 dates so storage stays light
    final keys = state.taskCompletions.keys.toList()..sort();
    final trimmed = <String, Map<String, String>>{};
    final startIdx = keys.length > 180 ? keys.length - 180 : 0;
    for (int i = startIdx; i < keys.length; i++) {
      trimmed[keys[i]] = state.taskCompletions[keys[i]]!;
    }
    await prefs.setString(_taskCompletionsPrefsKey, jsonEncode(trimmed));
  }

  static String _completionKeyForTask(TaskItem task) {
    final raw = task.originalTaskId ?? task.id;
    return raw.replaceFirst(RegExp(r'_p[12]$'), '');
  }

  /// Returns `'completed'`, `'skipped'`, or `'pending'` for [task] on [date].
  String getTaskStatusForDate(TaskItem task, DateTime date) {
    final dKey = SpecialDayProfile.dateKey(date);
    final tKey = _completionKeyForTask(task);
    final stored = state.taskCompletions[dKey]?[tKey];
    if (stored == 'completed' || stored == 'skipped') return stored!;
    if (task.taskType == 'single_date' && task.isCompleted) return 'completed';
    return 'pending';
  }

  /// Sets per-date status (`'completed'`, `'skipped'`, or `'pending'`) without
  /// ever mutating the permanent weekly routine or special-day template.
  Future<void> setTaskStatusForDate(
    TaskItem task,
    DateTime date,
    String status,
  ) async {
    final dKey = SpecialDayProfile.dateKey(date);
    final tKey = _completionKeyForTask(task);
    final nextMap = <String, Map<String, String>>{
      for (final e in state.taskCompletions.entries)
        e.key: Map<String, String>.from(e.value),
    };
    final dayMap = nextMap.putIfAbsent(dKey, () => <String, String>{});
    if (status == 'completed' || status == 'skipped') {
      dayMap[tKey] = status;
    } else {
      dayMap.remove(tKey);
      if (dayMap.isEmpty) nextMap.remove(dKey);
    }

    // Keep legacy single_date flag in sync for backward compatibility
    List<TaskItem>? nextTasks;
    if (task.taskType == 'single_date') {
      final idx = state.allTasks.indexWhere((t) => t.id == tKey || t.id == task.id);
      if (idx != -1) {
        nextTasks = List<TaskItem>.from(state.allTasks);
        nextTasks[idx] = nextTasks[idx].copyWith(isCompleted: status == 'completed');
      }
    }

    state = state.copyWith(
      taskCompletions: nextMap,
      allTasks: nextTasks ?? state.allTasks,
    );
    await _saveTaskCompletions();
    if (nextTasks != null) await _saveTasks();
  }

  /// Reloads per-date completions from SharedPreferences (e.g. after the user
  /// checks off a task from the Android Home Screen Widget or Notification).
  Future<void> reloadCompletionsFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final completionsJson = prefs.getString(_taskCompletionsPrefsKey);
      if (completionsJson == null || completionsJson.isEmpty) return;
      final decoded = jsonDecode(completionsJson) as Map<String, dynamic>;
      final loaded = <String, Map<String, String>>{};
      for (final entry in decoded.entries) {
        if (entry.value is Map) {
          loaded[entry.key] = (entry.value as Map)
              .map((k, v) => MapEntry(k.toString(), v.toString()));
        }
      }
      state = state.copyWith(taskCompletions: loaded);
    } catch (_) {}
  }

  /// Finds the highest-priority enabled [SpecialDayProfile] matching [date].
  SpecialDayProfile? resolveSpecialDayForDate(DateTime date) {
    final settings = ref.read(settingsProvider);
    final matches = state.specialDays
        .where(
          (sp) => sp.matchesDate(
            date,
            hijriOffsetDays: settings.hijriOffsetDays,
            hijriAutoAdjust: settings.hijriAutoAdjust,
          ),
        )
        .toList()
      ..sort((a, b) {
        final cmp = a.priority.compareTo(b.priority);
        return cmp != 0 ? cmp : a.createdAt.compareTo(b.createdAt);
      });
    return matches.isNotEmpty ? matches.first : null;
  }

  List<TaskItem> tasksForSpecialDay(String specialDayId) {
    return state.allTasks
        .where((t) => t.taskType == 'special_day' && t.templateId == specialDayId)
        .toList();
  }

  Future<SpecialDayProfile> addSpecialDay(SpecialDayProfile profile) async {
    final nextPriority = state.specialDays.isEmpty
        ? 0
        : state.specialDays.map((p) => p.priority).reduce((a, b) => a > b ? a : b) + 1;
    final created = profile.copyWith(priority: nextPriority);
    state = state.copyWith(specialDays: [...state.specialDays, created]);
    await _saveSpecialDays();
    return created;
  }

  Future<void> updateSpecialDay(SpecialDayProfile updated) async {
    final next = state.specialDays
        .map((p) => p.id == updated.id ? updated : p)
        .toList();
    state = state.copyWith(specialDays: next);
    await _saveSpecialDays();
  }

  Future<void> deleteSpecialDay(String specialDayId) async {
    final nextProfiles =
        state.specialDays.where((p) => p.id != specialDayId).toList();
    final nextTasks = state.allTasks
        .where((t) => !(t.taskType == 'special_day' && t.templateId == specialDayId))
        .toList();
    state = state.copyWith(specialDays: nextProfiles, allTasks: nextTasks);
    await _saveSpecialDays();
    await _saveTasks();
  }

  Future<void> reorderSpecialDays(int oldIndex, int newIndex) async {
    final list = List<SpecialDayProfile>.from(state.specialDays);
    if (oldIndex < newIndex) newIndex -= 1;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    final reindexed = [
      for (int i = 0; i < list.length; i++) list[i].copyWith(priority: i),
    ];
    state = state.copyWith(specialDays: reindexed);
    await _saveSpecialDays();
  }

  Future<int> clearTasksForSpecialDay(String specialDayId) async {
    final before = state.allTasks.length;
    final remaining = state.allTasks
        .where((t) => !(t.taskType == 'special_day' && t.templateId == specialDayId))
        .toList();
    final removed = before - remaining.length;
    if (removed > 0) {
      state = state.copyWith(allTasks: remaining);
      await _saveTasks();
    }
    return removed;
  }

  Future<int> importWeekdayToSpecialDay({
    required String specialDayId,
    required String sourceRoutineId,
    required int sourceWeekday,
    bool replaceExisting = false,
  }) async {
    final incoming = tasksForRoutineWeekday(sourceRoutineId, sourceWeekday);
    if (incoming.isEmpty) return 0;

    final existing = tasksForSpecialDay(specialDayId);
    final baseTasks = replaceExisting
        ? state.allTasks
            .where((t) => !(t.taskType == 'special_day' && t.templateId == specialDayId))
            .toList()
        : List<TaskItem>.from(state.allTasks);

    final added = <TaskItem>[];
    for (final src in incoming) {
      if (!replaceExisting &&
          existing.any(
            (e) =>
                e.title.trim() == src.title.trim() &&
                e.startTime.hour == src.startTime.hour &&
                e.startTime.minute == src.startTime.minute,
          )) {
        continue;
      }
      added.add(
        src.copyWith(
          id: const Uuid().v4(),
          taskType: 'special_day',
          templateId: specialDayId,
          weekday: null,
          isCompleted: false,
        ),
      );
    }

    if (added.isEmpty && !replaceExisting) return 0;
    state = state.copyWith(allTasks: [...baseTasks, ...added]);
    await _saveTasks();
    return added.length;
  }

  /// Resolves which weekly schedule profile applies on [date]:
  /// 1) manual override if set and still exists,
  /// 2) highest-priority non-primary profile whose date range covers [date],
  /// 3) the Primary profile (if one is set), else null.
  WeeklyScheduleProfile? resolveActiveRoutineForDate(
    DateTime date, {
    String? manualOverrideId,
  }) {
    final profiles = state.weeklyProfiles;
    if (profiles.isEmpty) return null;

    if (manualOverrideId != null && manualOverrideId.isNotEmpty) {
      final manual = profiles.where((p) => p.id == manualOverrideId);
      if (manual.isNotEmpty) return manual.first;
    }

    final matchingDated = profiles.where((p) => p.coversDate(date)).toList()
      ..sort((a, b) {
        final cmp = a.priority.compareTo(b.priority);
        return cmp != 0 ? cmp : a.createdAt.compareTo(b.createdAt);
      });
    if (matchingDated.isNotEmpty) return matchingDated.first;

    final primary = profiles.where((p) => p.isPrimary);
    return primary.isNotEmpty ? primary.first : null;
  }

  List<TaskItem> tasksForRoutineWeekday(String routineId, int weekday) {
    return state.allTasks.where((t) {
      if (t.taskType != 'weekly_routine') return false;
      final taskRoutineId = t.routineId ?? WeeklyScheduleProfile.defaultPrimaryId;
      return taskRoutineId == routineId && t.weekday == weekday;
    }).toList();
  }

  List<WeeklyScheduleProfile> findOverlappingProfiles(
    DateTime start,
    DateTime end, {
    String? excludeId,
  }) {
    return state.weeklyProfiles.where((p) {
      if (excludeId != null && p.id == excludeId) return false;
      return p.overlapsRange(start, end);
    }).toList();
  }

  Future<WeeklyScheduleProfile> addWeeklyProfile({
    required String name,
    DateTime? startDate,
    DateTime? endDate,
    bool makePrimary = false,
  }) async {
    final nextPriority = state.weeklyProfiles.isEmpty
        ? 0
        : state.weeklyProfiles.map((p) => p.priority).reduce((a, b) => a > b ? a : b) + 1;
    final profile = WeeklyScheduleProfile(
      id: const Uuid().v4(),
      name: name.trim(),
      startDate: startDate,
      endDate: endDate,
      priority: nextPriority,
      isPrimary: makePrimary,
    );
    final updated = [
      for (final p in state.weeklyProfiles)
        makePrimary ? p.copyWith(isPrimary: false) : p,
      profile,
    ];
    state = state.copyWith(weeklyProfiles: updated);
    await _saveWeeklyProfiles();
    return profile;
  }

  Future<void> updateWeeklyProfile(WeeklyScheduleProfile updatedProfile) async {
    final updated = state.weeklyProfiles.map((p) {
      if (p.id == updatedProfile.id) return updatedProfile;
      if (updatedProfile.isPrimary) return p.copyWith(isPrimary: false);
      return p;
    }).toList();
    state = state.copyWith(weeklyProfiles: updated);
    await _saveWeeklyProfiles();
  }

  /// Sets [id] as Primary (suspending its saved date range while Primary),
  /// or clears Primary status from all schedules when [id] is null.
  Future<void> setPrimaryWeeklyProfile(String? id) async {
    final updated = state.weeklyProfiles
        .map((p) => p.copyWith(isPrimary: id != null && p.id == id))
        .toList();
    state = state.copyWith(weeklyProfiles: updated);
    await _saveWeeklyProfiles();
  }

  Future<void> reorderWeeklyProfiles(int oldIndex, int newIndex) async {
    final list = List<WeeklyScheduleProfile>.from(state.weeklyProfiles);
    if (oldIndex < newIndex) newIndex -= 1;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    final reindexed = [
      for (int i = 0; i < list.length; i++) list[i].copyWith(priority: i),
    ];
    state = state.copyWith(weeklyProfiles: reindexed);
    await _saveWeeklyProfiles();
  }

  Future<void> deleteWeeklyProfile(String id) async {
    final remainingProfiles = state.weeklyProfiles.where((p) => p.id != id).toList();
    final remainingTasks = state.allTasks
        .where(
          (t) =>
              !(t.taskType == 'weekly_routine' &&
                  (t.routineId ?? WeeklyScheduleProfile.defaultPrimaryId) == id),
        )
        .toList();
    if (ref.read(settingsProvider).manualActiveRoutineId == id) {
      await ref.read(settingsProvider.notifier).setManualActiveRoutineId(null);
    }
    state = state.copyWith(
      weeklyProfiles: remainingProfiles,
      allTasks: remainingTasks,
    );
    await _saveWeeklyProfiles();
    await _saveTasks();
  }

  // حفظ المهام والقوالب
  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(state.allTasks.map((t) => t.toJson()).toList());
    await prefs.setString(_tasksPrefsKey, jsonStr);
  }

  Future<void> _saveTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(state.templates.map((t) => t.toJson()).toList());
    await prefs.setString(_templatesPrefsKey, jsonStr);
  }

  // إضافة مهمة جديدة
  Future<void> addTask(TaskItem task) async {
    state = state.copyWith(allTasks: [...state.allTasks, task]);
    await _saveTasks();
  }

  /// Adds multiple tasks in a single state update and storage write.
  Future<void> addTasksBatch(List<TaskItem> tasks) async {
    if (tasks.isEmpty) return;
    state = state.copyWith(allTasks: [...state.allTasks, ...tasks]);
    await _saveTasks();
  }

  /// Removes all routine tasks of [taskType] for [weekday] and returns removed count.
  Future<int> clearRoutineForWeekday(
    int weekday, {
    String taskType = 'weekly_routine',
    String routineId = WeeklyScheduleProfile.defaultPrimaryId,
  }) async {
    final before = state.allTasks.length;
    final remaining = state.allTasks.where((t) {
      if (t.taskType != taskType || t.weekday != weekday) return true;
      if (taskType == 'weekly_routine') {
        final rId = t.routineId ?? WeeklyScheduleProfile.defaultPrimaryId;
        return rId != routineId;
      }
      return false;
    }).toList();
    final removed = before - remaining.length;
    if (removed > 0) {
      state = state.copyWith(allTasks: remaining);
      await _saveTasks();
    }
    return removed;
  }

  // حذف مهمة
  Future<void> deleteTask(String taskId) async {
    state = state.copyWith(
      allTasks: state.allTasks.where((t) => t.id != taskId && t.originalTaskId != taskId).toList(),
    );
    await _saveTasks();
  }

  // حذف مهمة لتاريخ محدد فقط (دون التأثير على الروتين الأسبوعي في باقي الأيام)
  Future<void> deleteTaskForDate(TaskItem task, DateTime date) async {
    // 1. إذا كانت المهمة مخصصة ليوم واحد فقط (single_date أو special_day)
    if (task.taskType == 'single_date' || task.taskType == 'special_day') {
      final deleteId = task.originalTaskId ?? task.id;
      state = state.copyWith(
        allTasks: state.allTasks.where((t) => t.id != deleteId && t.id != task.id && t.originalTaskId != deleteId).toList(),
      );
      await _saveTasks();
      return;
    }

    // 2. إذا كانت المهمة قادمة من الروتين الأسبوعي أو رمضان:
    // نقوم بتخصيص هذا اليوم كـ special_day يحتوي على باقي مهام اليوم باستثناء المهمة المحذوفة
    final weekday = date.weekday;
    final settings = ref.read(settingsProvider);
    
    // جلب المهام الروتينية لليوم
    final activeProfile = resolveActiveRoutineForDate(
      date,
      manualOverrideId: settings.manualActiveRoutineId,
    );
    final List<TaskItem> routineTasks = activeProfile == null
        ? const []
        : tasksForRoutineWeekday(activeProfile.id, weekday);

    // استبعاد المهمة المراد حذفها
    final targetId = task.originalTaskId ?? task.id;
    final remainingRoutine = routineTasks.where((t) => t.id != targetId && t.id != task.id).toList();

    // تحويل المهام الروتينية المتبقية إلى مهام special_day لهذا اليوم
    final newSpecialDayTasks = remainingRoutine.map((src) {
      final start = DateTime(date.year, date.month, date.day, src.startTime.hour, src.startTime.minute);
      var end = DateTime(date.year, date.month, date.day, src.endTime.hour, src.endTime.minute);
      if (end.isBefore(start)) end = end.add(const Duration(days: 1));

      return TaskItem(
        id: const Uuid().v4(),
        title: src.title,
        description: src.description,
        startTime: start,
        endTime: end,
        taskType: 'special_day',
        weekday: weekday,
        isSleepTime: src.isSleepTime,
        prayerReaction: src.prayerReaction,
        isFlexible: src.isFlexible,
        priority: src.priority,
      );
    }).toList();

    // إزالة أي مهام قديمة لنفس التاريخ المخصص
    final otherTasks = state.allTasks.where((t) {
      if (t.taskType == 'special_day' &&
          t.startTime.year == date.year &&
          t.startTime.month == date.month &&
          t.startTime.day == date.day) {
        return false;
      }
      return true;
    }).toList();

    state = state.copyWith(allTasks: [...otherTasks, ...newSpecialDayTasks]);
    await _saveTasks();
  }

  // تحديث مهمة
  Future<void> updateTask(TaskItem updatedTask) async {
    final targetId = updatedTask.originalTaskId ?? updatedTask.id;
    final index = state.allTasks.indexWhere((t) => t.id == updatedTask.id || t.id == targetId);

    if (index != -1) {
      final updatedList = List<TaskItem>.from(state.allTasks);
      updatedList[index] = updatedTask.copyWith(id: state.allTasks[index].id);
      state = state.copyWith(allTasks: updatedList);
    } else {
      // إذا كانت مهمة روتينية مولدة ديناميكياً ليوم معين، نضيف نسخة مخصصة لهذا اليوم
      state = state.copyWith(allTasks: [...state.allTasks, updatedTask]);
    }
    await _saveTasks();
  }

  // تعديل مهمة مع خيار تطبيق التعديل على الروتين الأسبوعي أو اليوم المحدد فقط
  Future<void> updateTaskForDate({
    required TaskItem originalTask,
    required TaskItem updatedTask,
    required DateTime date,
    required bool applyToWeeklyRoutine,
  }) async {
    final originalId = originalTask.originalTaskId ?? originalTask.id;

    if (applyToWeeklyRoutine) {
      // 1. تطبيق التعديل على القالب العام في الروتين الأسبوعي
      final index = state.allTasks.indexWhere((t) => t.id == originalId || t.id == originalTask.id);
      if (index != -1) {
        final updatedList = List<TaskItem>.from(state.allTasks);
        updatedList[index] = updatedTask.copyWith(
          id: state.allTasks[index].id,
          taskType: state.allTasks[index].taskType,
          weekday: state.allTasks[index].weekday,
        );
        state = state.copyWith(allTasks: updatedList);
      } else {
        state = state.copyWith(allTasks: [...state.allTasks, updatedTask]);
      }
      await _saveTasks();
      return;
    }

    // 2. تطبيق التعديل على هذا اليوم المحدد فقط:
    // إذا كانت المهمة مخصصة لليوم فقط (single_date أو special_day)
    if (originalTask.taskType == 'single_date' || originalTask.taskType == 'special_day') {
      final index = state.allTasks.indexWhere((t) => t.id == originalTask.id || t.id == originalId);
      if (index != -1) {
        final updatedList = List<TaskItem>.from(state.allTasks);
        updatedList[index] = updatedTask.copyWith(id: state.allTasks[index].id);
        state = state.copyWith(allTasks: updatedList);
      } else {
        state = state.copyWith(allTasks: [...state.allTasks, updatedTask]);
      }
      await _saveTasks();
      return;
    }

    // إذا كانت المهمة قادمة من الروتين الأسبوعي: نخصص هذا اليوم كـ special_day
    final weekday = date.weekday;
    final settings = ref.read(settingsProvider);
    final activeProfile = resolveActiveRoutineForDate(
      date,
      manualOverrideId: settings.manualActiveRoutineId,
    );
    final List<TaskItem> routineTasks = activeProfile == null
        ? const []
        : tasksForRoutineWeekday(activeProfile.id, weekday);

    final newSpecialDayTasks = routineTasks.map((src) {
      if (src.id == originalId || src.id == originalTask.id) {
        return updatedTask.copyWith(
          id: const Uuid().v4(),
          taskType: 'special_day',
          weekday: weekday,
        );
      }
      final start = DateTime(date.year, date.month, date.day, src.startTime.hour, src.startTime.minute);
      var end = DateTime(date.year, date.month, date.day, src.endTime.hour, src.endTime.minute);
      if (end.isBefore(start)) end = end.add(const Duration(days: 1));

      return TaskItem(
        id: const Uuid().v4(),
        title: src.title,
        description: src.description,
        startTime: start,
        endTime: end,
        taskType: 'special_day',
        weekday: weekday,
        isSleepTime: src.isSleepTime,
        prayerReaction: src.prayerReaction,
        isFlexible: src.isFlexible,
        priority: src.priority,
      );
    }).toList();

    // إزالة أي مهام مخصصة قديمة لنفس التاريخ
    final otherTasks = state.allTasks.where((t) {
      if (t.taskType == 'special_day' &&
          t.startTime.year == date.year &&
          t.startTime.month == date.month &&
          t.startTime.day == date.day) {
        return false;
      }
      return true;
    }).toList();

    state = state.copyWith(allTasks: [...otherTasks, ...newSpecialDayTasks]);
    await _saveTasks();
  }

  // إضافة قالب جديد
  Future<void> addTemplate(ScheduleTemplate template) async {
    state = state.copyWith(templates: [...state.templates, template]);
    await _saveTemplates();
  }

  // حذف قالب
  Future<void> deleteTemplate(String templateId) async {
    // احذف المهام المرتبطة بالقالب أيضاً
    state = state.copyWith(
      templates: state.templates.where((t) => t.id != templateId).toList(),
      allTasks: state.allTasks.where((t) => t.templateId != templateId).toList(),
    );
    await _saveTemplates();
    await _saveTasks();
  }

  // تحليل الاستنساخ: جلب المهام المستوردة وفحص التعارضات مع استبعاد المتطابقة تماماً تلقائياً
  Map<String, dynamic> analyzeCloneOperation({
    required List<TaskItem> incomingTasks,
    required String targetTaskType,
    int? targetWeekday,
    DateTime? targetDate,
    String targetRoutineId = WeeklyScheduleProfile.defaultPrimaryId,
  }) {
    // 1. تحديد المهام الموجودة مسبقاً في الوجهة
    final existingTargetTasks = state.allTasks.where((t) {
      if (t.taskType != targetTaskType) return false;
      if (targetTaskType == 'weekly_routine') {
        final rId = t.routineId ?? WeeklyScheduleProfile.defaultPrimaryId;
        if (rId != targetRoutineId) return false;
      }
      if (targetWeekday != null && t.weekday != targetWeekday) return false;
      if (targetDate != null) {
        final isSameDate = t.startTime.year == targetDate.year &&
            t.startTime.month == targetDate.month &&
            t.startTime.day == targetDate.day;
        if (!isSameDate) return false;
      }
      return true;
    }).toList();

    // 2. استبعاد المهام المتطابقة تماماً (Exact Duplicates) بغض النظر عن الاختيار
    final nonDuplicateIncoming = incomingTasks.where((src) {
      return !existingTargetTasks.any((dest) =>
          src.title.trim() == dest.title.trim() &&
          src.startTime.hour == dest.startTime.hour &&
          src.startTime.minute == dest.startTime.minute &&
          src.endTime.hour == dest.endTime.hour &&
          src.endTime.minute == dest.endTime.minute &&
          src.isSleepTime == dest.isSleepTime);
    }).toList();

    // 3. فحص المهام التي تتعارض في الوقت مع المهام الموجودة
    final conflictingIncoming = nonDuplicateIncoming.where((src) {
      return existingTargetTasks.any((dest) => _hasTimeConflict(src, dest));
    }).toList();

    return {
      'existingTargetTasks': existingTargetTasks,
      'nonDuplicateIncoming': nonDuplicateIncoming,
      'conflictingIncoming': conflictingIncoming,
      'hasConflicts': conflictingIncoming.isNotEmpty,
    };
  }

  // تنفيذ استنساخ المهام بحسب الوضع المختار ('replace', 'skip_conflicts', 'add_all')
  Future<int> executeCloneTasks({
    required List<TaskItem> nonDuplicateIncoming,
    required List<TaskItem> existingTargetTasks,
    required String targetTaskType,
    int? targetWeekday,
    DateTime? targetDate,
    String targetRoutineId = WeeklyScheduleProfile.defaultPrimaryId,
    required String mode, // 'replace', 'skip_conflicts', 'add_all'
  }) async {
    if (nonDuplicateIncoming.isEmpty) {
      return 0;
    }

    List<TaskItem> tasksToAdd = [];

    if (mode == 'replace') {
      final targetTaskIds = existingTargetTasks.map((t) => t.id).toSet();
      final remainingTasks = state.allTasks.where((t) => !targetTaskIds.contains(t.id)).toList();

      for (final src in nonDuplicateIncoming) {
        tasksToAdd.add(_createClonedTask(src, targetTaskType, targetWeekday, targetDate, targetRoutineId: targetRoutineId));
      }

      state = state.copyWith(allTasks: [...remainingTasks, ...tasksToAdd]);
      await _saveTasks();
      return tasksToAdd.length;
    }

    if (mode == 'skip_conflicts') {
      for (final src in nonDuplicateIncoming) {
        final hasConflict = existingTargetTasks.any((dest) => _hasTimeConflict(src, dest));
        if (!hasConflict) {
          tasksToAdd.add(_createClonedTask(src, targetTaskType, targetWeekday, targetDate, targetRoutineId: targetRoutineId));
        }
      }

      if (tasksToAdd.isEmpty) {
        return 0;
      }

      state = state.copyWith(allTasks: [...state.allTasks, ...tasksToAdd]);
      await _saveTasks();
      return tasksToAdd.length;
    }

    // mode == 'add_all'
    for (final src in nonDuplicateIncoming) {
      tasksToAdd.add(_createClonedTask(src, targetTaskType, targetWeekday, targetDate, targetRoutineId: targetRoutineId));
    }

    state = state.copyWith(allTasks: [...state.allTasks, ...tasksToAdd]);
    await _saveTasks();
    return tasksToAdd.length;
  }

  bool _hasTimeConflict(TaskItem a, TaskItem b) {
    final aStart = a.startTime.hour * 60 + a.startTime.minute;
    var aEnd = a.endTime.hour * 60 + a.endTime.minute;
    if (aEnd <= aStart) aEnd += 24 * 60;

    final bStart = b.startTime.hour * 60 + b.startTime.minute;
    var bEnd = b.endTime.hour * 60 + b.endTime.minute;
    if (bEnd <= bStart) bEnd += 24 * 60;

    return aStart < bEnd && aEnd > bStart;
  }

  TaskItem _createClonedTask(
    TaskItem src,
    String targetTaskType,
    int? targetWeekday,
    DateTime? targetDate, {
    String targetRoutineId = WeeklyScheduleProfile.defaultPrimaryId,
  }) {
    DateTime start;
    DateTime end;

    if (targetDate != null) {
      start = DateTime(targetDate.year, targetDate.month, targetDate.day, src.startTime.hour, src.startTime.minute);
      end = DateTime(targetDate.year, targetDate.month, targetDate.day, src.endTime.hour, src.endTime.minute);
      if (end.isBefore(start)) end = end.add(const Duration(days: 1));
    } else {
      start = src.startTime;
      end = src.endTime;
    }

    return TaskItem(
      id: const Uuid().v4(),
      title: src.title,
      description: src.description,
      startTime: start,
      endTime: end,
      taskType: targetTaskType,
      weekday: targetWeekday,
      routineId: targetTaskType == 'weekly_routine' ? targetRoutineId : null,
      isSleepTime: src.isSleepTime,
      prayerReaction: src.prayerReaction,
      isFlexible: src.isFlexible,
      priority: src.priority,
    );
  }

  // نسخ روتين يوم معين من أيام الأسبوع إلى يوم مميز كنسخة قابلة للتعديل
  Future<void> copyWeekdayToSpecialDay(int fromWeekday, DateTime targetDate) async {
    final settings = ref.read(settingsProvider);
    final activeProfile = resolveActiveRoutineForDate(
      targetDate,
      manualOverrideId: settings.manualActiveRoutineId,
    );
    final weeklyTasks = activeProfile == null
        ? <TaskItem>[]
        : tasksForRoutineWeekday(activeProfile.id, fromWeekday);
    final analysis = analyzeCloneOperation(
      incomingTasks: weeklyTasks,
      targetTaskType: 'special_day',
      targetDate: targetDate,
    );
    await executeCloneTasks(
      nonDuplicateIncoming: analysis['nonDuplicateIncoming'],
      existingTargetTasks: analysis['existingTargetTasks'],
      targetTaskType: 'special_day',
      targetDate: targetDate,
      mode: 'replace',
    );
  }

  // جلب المهام وتكييفها ديناميكياً ليوم معين مع دعم المهام الممتدة عبر منتصف الليل
  List<TaskItem> getAdjustedTasksForDate(DateTime date, PrayerTimes prayers) {
    final settings = ref.read(settingsProvider);
    final weekday = date.weekday; // 1 (الاثنين) - 7 (الأحد) فلاتر الافتراضي
    final yesterday = date.subtract(const Duration(days: 1));
    final yesterdayWeekday = yesterday.weekday;

    // 1. فحص وجود "يوم مميز" مطبّق على هذا التاريخ (سواء بتاريخ مباشر أو تكرار شهري/سنوي)
    List<TaskItem> dayTasks = [];
    final matchedSpecial = resolveSpecialDayForDate(date);
    if (matchedSpecial != null) {
      final spTasks = tasksForSpecialDay(matchedSpecial.id);
      if (spTasks.isNotEmpty) {
        dayTasks = _mapTasksToDate(spTasks, date);
      }
    }
    if (dayTasks.isEmpty) {
      dayTasks = state.allTasks.where((t) {
        return t.taskType == 'special_day' &&
            (t.templateId == null || t.templateId!.isEmpty) &&
            t.startTime.year == date.year &&
            t.startTime.month == date.month &&
            t.startTime.day == date.day;
      }).toList();
    }

    // 2. إذا لم يكن هناك جدول مخصص لهذا التاريخ، نعتمد الجدول الأسبوعي النشط لهذا التاريخ
    if (dayTasks.isEmpty) {
      final activeProfile = resolveActiveRoutineForDate(
        date,
        manualOverrideId: settings.manualActiveRoutineId,
      );
      if (activeProfile != null) {
        final weeklyTasks = tasksForRoutineWeekday(activeProfile.id, weekday);
        dayTasks = _mapTasksToDate(weeklyTasks, date);
      }
    }

    // 3. جلب ودمج المهام العادية المؤقتة (single_date) لهذا اليوم المحدد
    final singleTasks = state.allTasks.where((t) {
      return t.taskType == 'single_date' &&
          t.startTime.year == date.year &&
          t.startTime.month == date.month &&
          t.startTime.day == date.day;
    }).toList();

    List<TaskItem> mergedTasks = [...dayTasks, ...singleTasks];

    // 4. الذكاء الفائق: جلب تكملة المهام الممتدة من الأمس عبر منتصف الليل (Overnight Task Continuation)
    final startOfToday = DateTime(date.year, date.month, date.day, 0, 0);

    // أ) فحص المهام المؤقتة أو الخاصة بيوم أمس التي تمتد لليوم
    final yesterdayAdhocTasks = state.allTasks.where((t) {
      final isYesterday = t.startTime.year == yesterday.year &&
          t.startTime.month == yesterday.month &&
          t.startTime.day == yesterday.day;
      return isYesterday && t.endTime.isAfter(startOfToday);
    }).toList();

    for (final task in yesterdayAdhocTasks) {
      final continuationEnd = DateTime(date.year, date.month, date.day, task.endTime.hour, task.endTime.minute);
      if (continuationEnd.isAfter(startOfToday)) {
        mergedTasks.add(task.copyWith(
          id: 'continuation_${task.id}',
          title: task.title,
          description: task.description.isNotEmpty ? task.description : 'مهمة ممتدة عبر منتصف الليل من اليوم السابق',
          startTime: startOfToday,
          endTime: continuationEnd,
          isContinuation: true,
          originalTaskId: task.id,
        ));
      }
    }

    // ب) فحص المهام الروتينية ليوم أمس إن لم تكن هناك مهام خاصة واستمر روتينها لصباح اليوم
    final yesterdaySpecialTasks = state.allTasks.where((t) {
      return t.taskType == 'special_day' &&
          t.startTime.year == yesterday.year &&
          t.startTime.month == yesterday.month &&
          t.startTime.day == yesterday.day;
    }).toList();

    if (yesterdaySpecialTasks.isEmpty) {
      final yesterdayProfile = resolveActiveRoutineForDate(
        yesterday,
        manualOverrideId: settings.manualActiveRoutineId,
      );
      final List<TaskItem> yesterdayRoutine = yesterdayProfile == null
          ? const []
          : tasksForRoutineWeekday(yesterdayProfile.id, yesterdayWeekday);

      for (final rTask in yesterdayRoutine) {
        final rStart = rTask.startTime;
        final rEnd = rTask.endTime;
        final crossesMidnight = rEnd.isBefore(rStart) || (rEnd.day != rStart.day) || (rEnd.hour < rStart.hour);
        if (crossesMidnight) {
          final continuationEnd = DateTime(date.year, date.month, date.day, rEnd.hour, rEnd.minute);
          if (continuationEnd.isAfter(startOfToday)) {
            mergedTasks.add(rTask.copyWith(
              id: 'routine_continuation_${rTask.id}_${date.day}',
              title: rTask.title,
              description: rTask.description.isNotEmpty ? rTask.description : 'روتين ممتد عبر منتصف الليل من اليوم السابق',
              startTime: startOfToday,
              endTime: continuationEnd,
              isContinuation: true,
              originalTaskId: rTask.id,
            ));
          }
        }
      }
    }

    // 5. تطبيق خوارزمية التكيف والتزامن مع أوقات الصلاة المخصصة لكل صلاة
    final adjuster = ScheduleAdjuster(prayerConfigs: settings.prayerConfigs);
    final adjusted = adjuster.adjustSchedule(mergedTasks, prayers);
    return adjusted.map((t) {
      if (t.taskType == 'prayer_block' || t.taskType == 'free_time') return t;
      final st = getTaskStatusForDate(t, date);
      return t.copyWith(isCompleted: st == 'completed');
    }).toList();
  }

  // دالة مساعدة لنسخ المهام الروتينية لليوم المستهدف مع مراعاة عبور منتصف الليل
  List<TaskItem> _mapTasksToDate(List<TaskItem> tasks, DateTime targetDate) {
    return tasks.map((t) {
      final start = DateTime(targetDate.year, targetDate.month, targetDate.day, t.startTime.hour, t.startTime.minute);
      var end = DateTime(targetDate.year, targetDate.month, targetDate.day, t.endTime.hour, t.endTime.minute);
      if (end.isBefore(start) || (t.endTime.day != t.startTime.day) || (t.endTime.hour < t.startTime.hour)) {
        end = end.add(const Duration(days: 1));
      }
      return t.copyWith(startTime: start, endTime: end);
    }).toList();
  }

  // فحص التعارضات عند إضافة مهمة مؤقتة جديدة
  List<TaskItem> checkOverlappingTasks(TaskItem newTask) {
    return state.allTasks.where((t) {
      // فقط نفحص المهام المقررة في نفس التاريخ والمستقبلية وغير المنتهية
      if (t.startTime.year == newTask.startTime.year &&
          t.startTime.month == newTask.startTime.month &&
          t.startTime.day == newTask.startTime.day &&
          t.id != newTask.id) {
        
        // شرط التقاطع
        return newTask.startTime.isBefore(t.endTime) && newTask.endTime.isAfter(t.startTime);
      }
      return false;
    }).toList();
  }

  // حل التعارضات بالقص أو الحذف
  Future<void> resolveConflictingTasks(TaskItem newTask, List<TaskItem> conflicts, String action) async {
    List<TaskItem> updatedTasks = List.from(state.allTasks);

    if (action == 'delete') {
      // حذف المهام المتعارضة تماماً
      final idsToDelete = conflicts.map((c) => c.id).toSet();
      updatedTasks = updatedTasks.where((t) => !idsToDelete.contains(t.id)).toList();
    } else if (action == 'trim') {
      // قص المهام المتعارضة
      for (var conflict in conflicts) {
        final index = updatedTasks.indexWhere((t) => t.id == conflict.id);
        if (index != -1) {
          final task = updatedTasks[index];
          // إذا كانت المهمة المتعارضة تبدأ قبل المهمة الجديدة
          if (task.startTime.isBefore(newTask.startTime)) {
            // نقص نهايتها لتنتهي عند بدء الجديدة
            updatedTasks[index] = task.copyWith(endTime: newTask.startTime);
          } 
          // إذا كانت تبدأ في منتصف أو بعد المهمة الجديدة وتطول بعدها
          else if (task.endTime.isAfter(newTask.endTime)) {
            // نقص بدايتها لتبدأ فور انتهاء الجديدة
            updatedTasks[index] = task.copyWith(startTime: newTask.endTime);
          }
        }
      }
    }

    // إضافة المهمة الجديدة
    updatedTasks.add(newTask);
    state = state.copyWith(allTasks: updatedTasks);
    await _saveTasks();
  }

  /// Replaces local schedule tasks, templates, weekly profiles, special days & completions with cloud-synced copies.
  Future<void> replaceFromSync(
    List<TaskItem> tasks,
    List<ScheduleTemplate> templates, {
    List<WeeklyScheduleProfile>? weeklyProfiles,
    List<SpecialDayProfile>? specialDays,
    Map<String, Map<String, String>>? taskCompletions,
  }) async {
    final nextProfiles = (weeklyProfiles != null && weeklyProfiles.isNotEmpty)
        ? List<WeeklyScheduleProfile>.from(weeklyProfiles)
        : state.weeklyProfiles;
    final nextSpecials = specialDays != null
        ? List<SpecialDayProfile>.from(specialDays)
        : state.specialDays;
    final nextCompletions = taskCompletions != null
        ? {
            for (final e in taskCompletions.entries)
              e.key: Map<String, String>.from(e.value),
          }
        : state.taskCompletions;
    state = ScheduleState(
      allTasks: List<TaskItem>.from(tasks),
      templates: List<ScheduleTemplate>.from(templates),
      weeklyProfiles: nextProfiles,
      specialDays: nextSpecials,
      taskCompletions: nextCompletions,
      isLoading: false,
    );
    await _saveTasks();
    await _saveTemplates();
    await _saveWeeklyProfiles();
    await _saveSpecialDays();
    await _saveTaskCompletions();
  }

  /// Clears user schedule cache on sign-out so multiple accounts on the same
  /// device never mix data.
  Future<void> clearLocalForSignOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tasksPrefsKey);
    await prefs.remove(_templatesPrefsKey);
    await prefs.remove(_weeklyProfilesPrefsKey);
    await prefs.remove(_specialDaysPrefsKey);
    await prefs.remove(_taskCompletionsPrefsKey);
    state = ScheduleState(
      allTasks: [],
      templates: [],
      weeklyProfiles: [
        WeeklyScheduleProfile(
          id: WeeklyScheduleProfile.defaultPrimaryId,
          name: 'الجدول الأساسي',
          isPrimary: true,
          priority: 0,
        ),
      ],
      specialDays: [],
      taskCompletions: {},
      isLoading: false,
    );
  }
}

// الموفر العام لمدير الجدولة
final scheduleProvider = NotifierProvider<ScheduleNotifier, ScheduleState>(ScheduleNotifier.new);
