import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/models/schedule_template.dart';
import '../../../core/models/side_goal_item.dart';
import '../../../core/models/special_day_profile.dart';
import '../../../core/models/task_item.dart';
import '../../../core/models/weekly_schedule_profile.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../assistant/providers/ai_chat_provider.dart';
import '../../dashboard/providers/schedule_provider.dart';
import '../../goals/providers/side_goals_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/user_profile.dart';
import '../providers/user_profile_provider.dart';
import '../widgets/sync_conflict_dialog.dart';
import 'auth_service.dart';

class CloudSnapshotData {
  final bool exists;
  final Map<String, dynamic>? userDoc;
  final List<TaskItem> tasks;
  final List<ScheduleTemplate> templates;
  final List<WeeklyScheduleProfile> weeklyProfiles;
  final List<SpecialDayProfile> specialDays;
  final Map<String, Map<String, String>> taskCompletions;
  final List<Map<String, String>> aiChatMessages;
  final List<SideGoalItem> sideGoals;

  const CloudSnapshotData({
    required this.exists,
    this.userDoc,
    this.tasks = const [],
    this.templates = const [],
    this.weeklyProfiles = const [],
    this.specialDays = const [],
    this.taskCompletions = const {},
    this.aiChatMessages = const [],
    this.sideGoals = const [],
  });
}

class CloudSyncService {
  static const int _tasksPerChunk = 150;
  static const int _schemaVersion = 1;
  static const String _tourOnboardingKey = 'tour_onboarding_seen';
  static const String _lastSeenVersionKey = 'last_seen_app_version';
  static const String _completedToursKey = 'tour_completed_versions';

  /// Merges local and cloud task lists without duplicate IDs or identical time slots.
  static List<TaskItem> mergeTasks(
    List<TaskItem> local,
    List<TaskItem> cloud,
  ) {
    final byId = <String, TaskItem>{};
    final fingerprints = <String>{};

    String fingerprint(TaskItem t) =>
        '${t.title.trim()}|${t.taskType}|${t.routineId ?? ''}|${t.templateId ?? ''}|${t.weekday}|${t.startTime.hour}:${t.startTime.minute}|${t.endTime.hour}:${t.endTime.minute}|${t.taskType == 'single_date' || (t.taskType == 'special_day' && t.templateId == null) ? t.startTime.toIso8601String().substring(0, 10) : ''}';

    for (final t in cloud) {
      byId[t.id] = t;
      fingerprints.add(fingerprint(t));
    }
    for (final t in local) {
      final fp = fingerprint(t);
      if (!byId.containsKey(t.id) && !fingerprints.contains(fp)) {
        byId[t.id] = t;
        fingerprints.add(fp);
      }
    }
    return byId.values.toList();
  }

  /// Merges local and cloud template lists cleanly by ID.
  static List<ScheduleTemplate> mergeTemplates(
    List<ScheduleTemplate> local,
    List<ScheduleTemplate> cloud,
  ) {
    final byId = <String, ScheduleTemplate>{};
    for (final t in cloud) {
      byId[t.id] = t;
    }
    for (final t in local) {
      byId.putIfAbsent(t.id, () => t);
    }
    return byId.values.toList();
  }

  /// Merges local and cloud special day profiles cleanly by ID.
  static List<SpecialDayProfile> mergeSpecialDays(
    List<SpecialDayProfile> local,
    List<SpecialDayProfile> cloud,
  ) {
    final byId = <String, SpecialDayProfile>{};
    for (final s in cloud) {
      byId[s.id] = s;
    }
    for (final s in local) {
      byId.putIfAbsent(s.id, () => s);
    }
    final list = byId.values.toList()
      ..sort((a, b) => a.priority.compareTo(b.priority));
    return list;
  }

  /// Merges local and cloud per-date task completion statuses (keeps newest 180 dates).
  static Map<String, Map<String, String>> mergeTaskCompletions(
    Map<String, Map<String, String>> local,
    Map<String, Map<String, String>> cloud,
  ) {
    final merged = <String, Map<String, String>>{};
    for (final e in cloud.entries) {
      merged[e.key] = Map<String, String>.from(e.value);
    }
    for (final e in local.entries) {
      final bucket = merged.putIfAbsent(e.key, () => <String, String>{});
      for (final item in e.value.entries) {
        bucket.putIfAbsent(item.key, () => item.value);
      }
    }
    if (merged.length > 180) {
      final sortedKeys = merged.keys.toList()..sort();
      final dropCount = merged.length - 180;
      for (int i = 0; i < dropCount; i++) {
        merged.remove(sortedKeys[i]);
      }
    }
    return merged;
  }

  /// Merges local and cloud AI chat histories, keeping the newest 100 messages.
  static List<Map<String, String>> mergeAiChat(
    List<Map<String, String>> local,
    List<Map<String, String>> cloud,
  ) {
    if (local.isEmpty) return List<Map<String, String>>.from(cloud);
    if (cloud.isEmpty) return List<Map<String, String>>.from(local);
    final merged = List<Map<String, String>>.from(cloud);
    final seen = cloud.map((m) => '${m['role']}|${m['message']}').toSet();
    for (final m in local) {
      final key = '${m['role']}|${m['message']}';
      if (!seen.contains(key)) {
        merged.add(Map<String, String>.from(m));
        seen.add(key);
      }
    }
    return merged.length > AiChatNotifier.maxStoredMessages
        ? merged.sublist(merged.length - AiChatNotifier.maxStoredMessages)
        : merged;
  }

  /// Merges local and cloud flexible side goals cleanly by ID.
  static List<SideGoalItem> mergeSideGoals(
    List<SideGoalItem> local,
    List<SideGoalItem> cloud,
  ) {
    final byId = <String, SideGoalItem>{};
    for (final g in cloud) {
      byId[g.id] = g;
    }
    for (final g in local) {
      byId.putIfAbsent(g.id, () => g);
    }
    final list = byId.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Reads the cloud user document and all synced schedule chunks for [uid].
  static Future<CloudSnapshotData> fetchCloudSnapshot(String uid) async {
    if (!FirebaseBootstrap.isReady) {
      return const CloudSnapshotData(exists: false);
    }

    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(uid);
    final userSnap = await userRef.get();
    final chunkSnaps = await userRef.collection('sync_chunks').get();

    final tasks = <TaskItem>[];
    final templates = <ScheduleTemplate>[];
    final weeklyProfiles = <WeeklyScheduleProfile>[];
    final specialDays = <SpecialDayProfile>[];
    final taskCompletions = <String, Map<String, String>>{};
    final aiChatMessages = <Map<String, String>>[];
    final sideGoals = <SideGoalItem>[];

    final taskChunks = chunkSnaps.docs
        .where((d) => d.data()['chunkType'] == 'tasks')
        .toList()
      ..sort(
        (a, b) => ((a.data()['chunkIndex'] ?? 0) as int)
            .compareTo((b.data()['chunkIndex'] ?? 0) as int),
      );

    for (final doc in taskChunks) {
      final payload = doc.data()['payload'];
      if (payload is String && payload.isNotEmpty) {
        try {
          final decoded = jsonDecode(payload) as List<dynamic>;
          for (final item in decoded) {
            tasks.add(TaskItem.fromJson(Map<String, dynamic>.from(item as Map)));
          }
        } catch (_) {}
      }
    }

    final templateChunks = chunkSnaps.docs
        .where((d) => d.data()['chunkType'] == 'templates')
        .toList()
      ..sort(
        (a, b) => ((a.data()['chunkIndex'] ?? 0) as int)
            .compareTo((b.data()['chunkIndex'] ?? 0) as int),
      );

    for (final doc in templateChunks) {
      final payload = doc.data()['payload'];
      if (payload is String && payload.isNotEmpty) {
        try {
          final decoded = jsonDecode(payload) as List<dynamic>;
          for (final item in decoded) {
            templates.add(
              ScheduleTemplate.fromJson(Map<String, dynamic>.from(item as Map)),
            );
          }
        } catch (_) {}
      }
    }

    final weeklyProfileChunks = chunkSnaps.docs
        .where((d) => d.data()['chunkType'] == 'weekly_profiles')
        .toList();

    for (final doc in weeklyProfileChunks) {
      final payload = doc.data()['payload'];
      if (payload is String && payload.isNotEmpty) {
        try {
          final decoded = jsonDecode(payload) as List<dynamic>;
          for (final item in decoded) {
            if (item is Map) {
              weeklyProfiles.add(
                WeeklyScheduleProfile.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        } catch (_) {}
      }
    }

    final specialDayChunks = chunkSnaps.docs
        .where((d) => d.data()['chunkType'] == 'special_days')
        .toList();

    for (final doc in specialDayChunks) {
      final payload = doc.data()['payload'];
      if (payload is String && payload.isNotEmpty) {
        try {
          final decoded = jsonDecode(payload) as List<dynamic>;
          for (final item in decoded) {
            if (item is Map) {
              specialDays.add(
                SpecialDayProfile.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        } catch (_) {}
      }
    }

    final completionChunks = chunkSnaps.docs
        .where((d) => d.data()['chunkType'] == 'task_completions')
        .toList();

    for (final doc in completionChunks) {
      final payload = doc.data()['payload'];
      if (payload is String && payload.isNotEmpty) {
        try {
          final decoded = jsonDecode(payload) as Map<String, dynamic>;
          for (final entry in decoded.entries) {
            if (entry.value is Map) {
              taskCompletions[entry.key] = (entry.value as Map).map(
                (k, v) => MapEntry(k.toString(), v.toString()),
              );
            }
          }
        } catch (_) {}
      }
    }

    final aiChatChunks = chunkSnaps.docs
        .where((d) => d.data()['chunkType'] == 'ai_chat')
        .toList()
      ..sort(
        (a, b) => ((a.data()['chunkIndex'] ?? 0) as int)
            .compareTo((b.data()['chunkIndex'] ?? 0) as int),
      );

    for (final doc in aiChatChunks) {
      final payload = doc.data()['payload'];
      if (payload is String && payload.isNotEmpty) {
        try {
          final decoded = jsonDecode(payload) as List<dynamic>;
          for (final item in decoded) {
            if (item is Map) {
              final role = (item['role'] ?? '').toString();
              final msg = (item['message'] ?? '').toString();
              if ((role == 'user' || role == 'model') && msg.isNotEmpty) {
                aiChatMessages.add({'role': role, 'message': msg});
              }
            }
          }
        } catch (_) {}
      }
    }

    final sideGoalChunks = chunkSnaps.docs
        .where((d) => d.data()['chunkType'] == 'side_goals')
        .toList();

    for (final doc in sideGoalChunks) {
      final payload = doc.data()['payload'];
      if (payload is String && payload.isNotEmpty) {
        try {
          final decoded = jsonDecode(payload) as List<dynamic>;
          for (final item in decoded) {
            if (item is Map) {
              final parsed =
                  SideGoalItem.fromJson(Map<String, dynamic>.from(item));
              if (parsed.id.isNotEmpty && parsed.title.isNotEmpty) {
                sideGoals.add(parsed);
              }
            }
          }
        } catch (_) {}
      }
    }

    return CloudSnapshotData(
      exists: userSnap.exists ||
          tasks.isNotEmpty ||
          templates.isNotEmpty ||
          weeklyProfiles.isNotEmpty ||
          specialDays.isNotEmpty ||
          taskCompletions.isNotEmpty ||
          aiChatMessages.isNotEmpty ||
          sideGoals.isNotEmpty,
      userDoc: userSnap.data(),
      tasks: tasks,
      templates: templates,
      weeklyProfiles: weeklyProfiles,
      specialDays: specialDays,
      taskCompletions: taskCompletions,
      aiChatMessages: aiChatMessages,
      sideGoals: sideGoals,
    );
  }

  /// Writes user profile, non-secret preferences, tour state, and chunked
  /// tasks/templates strictly matching `firestore.rules`.
  static Future<void> pushAllToCloud({
    required String uid,
    required UserProfile profile,
    required SiyaqSettings settings,
    required List<TaskItem> tasks,
    required List<ScheduleTemplate> templates,
    List<WeeklyScheduleProfile> weeklyProfiles = const [],
    List<SpecialDayProfile> specialDays = const [],
    Map<String, Map<String, String>> taskCompletions = const {},
    List<Map<String, String>> aiChatMessages = const [],
    List<SideGoalItem> sideGoals = const [],
  }) async {
    if (!FirebaseBootstrap.isReady) return;

    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(uid);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final prefs = await SharedPreferences.getInstance();
    final onboardingSeen = prefs.getBool(_tourOnboardingKey) ?? false;
    final lastSeenVersion = prefs.getString(_lastSeenVersionKey);
    final completedTours =
        (prefs.getStringList(_completedToursKey) ?? const <String>[])
            .take(50)
            .toList();

    final cleanEmail = (profile.email != null &&
            RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
                .hasMatch(profile.email!.trim()))
        ? profile.email!.trim()
        : null;

    final cleanName = profile.displayName.trim().isEmpty
        ? 'مستخدم ميقاف'
        : (profile.displayName.trim().length > 80
            ? profile.displayName.trim().substring(0, 80)
            : profile.displayName.trim());

    final cleanCustomAvatar = (profile.customAvatarBase64 != null &&
            profile.customAvatarBase64!.length <= 120000)
        ? profile.customAvatarBase64
        : null;

    final rawBio = profile.bio?.trim() ?? '';
    final cleanBio = rawBio.isEmpty
        ? null
        : (rawBio.length > 160 ? rawBio.substring(0, 160) : rawBio);

    final existingSnap = await userRef.get();
    final userPayload = <String, dynamic>{
      'uid': uid,
      'displayName': cleanName,
      'email': cleanEmail,
      'bio': cleanBio,
      'avatarIndex': profile.avatarIndex.clamp(0, 49),
      'customAvatarBase64': cleanCustomAvatar,
      // Explicitly uses toSyncMap() — API keys & customEndpoints NEVER leave device.
      'settings': settings.toSyncMap(),
      'tourState': {
        'onboardingSeen': onboardingSeen,
        'lastSeenVersion': lastSeenVersion != null && lastSeenVersion.length <= 32
            ? lastSeenVersion
            : null,
        'completedTours': completedTours,
      },
      'updatedAt': nowIso,
      'lastSyncAt': nowIso,
      'schemaVersion': _schemaVersion,
    };

    if (!existingSnap.exists) {
      userPayload['createdAt'] = nowIso;
    }

    await userRef.set(userPayload, SetOptions(merge: true));

    // Sync tasks as chunks of up to 150 items under sync_chunks/tasks_<i>
    final chunksCol = userRef.collection('sync_chunks');
    final existingChunks = await chunksCol.get();
    final batch = db.batch();

    final int taskChunkCount =
        tasks.isEmpty ? 1 : (tasks.length / _tasksPerChunk).ceil();
    for (int i = 0; i < taskChunkCount; i++) {
      final start = i * _tasksPerChunk;
      final end = math.min(start + _tasksPerChunk, tasks.length);
      final slice = tasks.sublist(start, end).map((t) => t.toJson()).toList();
      final docRef = chunksCol.doc('tasks_$i');
      final exists = existingChunks.docs.any((d) => d.id == 'tasks_$i');
      final chunkData = <String, dynamic>{
        'uid': uid,
        'chunkType': 'tasks',
        'chunkIndex': i,
        'totalChunks': taskChunkCount,
        'payload': jsonEncode(slice),
        'updatedAt': nowIso,
        'schemaVersion': _schemaVersion,
      };
      if (!exists) chunkData['createdAt'] = nowIso;
      batch.set(docRef, chunkData, SetOptions(merge: true));
    }

    // Delete leftover higher-index task chunk docs
    for (final doc in existingChunks.docs) {
      if (doc.id.startsWith('tasks_')) {
        final idx = int.tryParse(doc.id.replaceFirst('tasks_', '')) ?? -1;
        if (idx >= taskChunkCount) {
          batch.delete(doc.reference);
        }
      }
    }

    // Sync templates chunk
    final tplDocRef = chunksCol.doc('templates_0');
    final tplExists = existingChunks.docs.any((d) => d.id == 'templates_0');
    final tplData = <String, dynamic>{
      'uid': uid,
      'chunkType': 'templates',
      'chunkIndex': 0,
      'totalChunks': 1,
      'payload': jsonEncode(templates.map((t) => t.toJson()).toList()),
      'updatedAt': nowIso,
      'schemaVersion': _schemaVersion,
    };
    if (!tplExists) tplData['createdAt'] = nowIso;
    batch.set(tplDocRef, tplData, SetOptions(merge: true));

    // Sync AI assistant chat history chunk
    final chatDocRef = chunksCol.doc('ai_chat_0');
    final chatExists = existingChunks.docs.any((d) => d.id == 'ai_chat_0');
    final trimmedChat = aiChatMessages.length > AiChatNotifier.maxStoredMessages
        ? aiChatMessages.sublist(
            aiChatMessages.length - AiChatNotifier.maxStoredMessages,
          )
        : aiChatMessages;
    final chatData = <String, dynamic>{
      'uid': uid,
      'chunkType': 'ai_chat',
      'chunkIndex': 0,
      'totalChunks': 1,
      'payload': jsonEncode(trimmedChat),
      'updatedAt': nowIso,
      'schemaVersion': _schemaVersion,
    };
    if (!chatExists) chatData['createdAt'] = nowIso;
    batch.set(chatDocRef, chatData, SetOptions(merge: true));

    // Sync weekly schedule profiles chunk
    final wpDocRef = chunksCol.doc('weekly_profiles_0');
    final wpExists = existingChunks.docs.any((d) => d.id == 'weekly_profiles_0');
    final wpData = <String, dynamic>{
      'uid': uid,
      'chunkType': 'weekly_profiles',
      'chunkIndex': 0,
      'totalChunks': 1,
      'payload': jsonEncode(weeklyProfiles.map((p) => p.toJson()).toList()),
      'updatedAt': nowIso,
      'schemaVersion': _schemaVersion,
    };
    if (!wpExists) wpData['createdAt'] = nowIso;
    batch.set(wpDocRef, wpData, SetOptions(merge: true));

    // Sync special day profiles chunk
    final sdDocRef = chunksCol.doc('special_days_0');
    final sdExists = existingChunks.docs.any((d) => d.id == 'special_days_0');
    final sdData = <String, dynamic>{
      'uid': uid,
      'chunkType': 'special_days',
      'chunkIndex': 0,
      'totalChunks': 1,
      'payload': jsonEncode(specialDays.map((s) => s.toJson()).toList()),
      'updatedAt': nowIso,
      'schemaVersion': _schemaVersion,
    };
    if (!sdExists) sdData['createdAt'] = nowIso;
    batch.set(sdDocRef, sdData, SetOptions(merge: true));

    // Sync per-date task completions chunk
    final tcDocRef = chunksCol.doc('task_completions_0');
    final tcExists = existingChunks.docs.any((d) => d.id == 'task_completions_0');
    final tcData = <String, dynamic>{
      'uid': uid,
      'chunkType': 'task_completions',
      'chunkIndex': 0,
      'totalChunks': 1,
      'payload': jsonEncode(taskCompletions),
      'updatedAt': nowIso,
      'schemaVersion': _schemaVersion,
    };
    if (!tcExists) tcData['createdAt'] = nowIso;
    batch.set(tcDocRef, tcData, SetOptions(merge: true));

    // Sync flexible side goals chunk
    final sgDocRef = chunksCol.doc('side_goals_0');
    final sgExists = existingChunks.docs.any((d) => d.id == 'side_goals_0');
    final sgData = <String, dynamic>{
      'uid': uid,
      'chunkType': 'side_goals',
      'chunkIndex': 0,
      'totalChunks': 1,
      'payload': jsonEncode(sideGoals.map((g) => g.toJson()).toList()),
      'updatedAt': nowIso,
      'schemaVersion': _schemaVersion,
    };
    if (!sgExists) sgData['createdAt'] = nowIso;
    batch.set(sgDocRef, sgData, SetOptions(merge: true));

    await batch.commit();
  }

  /// Compares two semantic version strings (e.g. "2.0.3" vs "2.0.1").
  static int compareSemVer(String a, String b) {
    final pa = a
        .trim()
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final pb = b
        .trim()
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e) ?? 0)
        .toList();
    final len = math.max(pa.length, pb.length);
    for (int i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  /// Applies tour state downloaded from Firestore without ever downgrading
  /// local `lastSeenVersion` to an older release.
  static Future<void> applyCloudTourState(Map<String, dynamic>? tourState) async {
    if (tourState == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (tourState['onboardingSeen'] == true) {
      await prefs.setBool(_tourOnboardingKey, true);
    }
    if (tourState['lastSeenVersion'] is String &&
        (tourState['lastSeenVersion'] as String).trim().isNotEmpty) {
      final cloudVer = (tourState['lastSeenVersion'] as String).trim();
      final localVer = prefs.getString(_lastSeenVersionKey);
      if (localVer == null ||
          localVer.trim().isEmpty ||
          compareSemVer(cloudVer, localVer) > 0) {
        await prefs.setString(_lastSeenVersionKey, cloudVer);
      }
    }
    if (tourState['completedTours'] is List) {
      final list = (tourState['completedTours'] as List)
          .map((e) => e.toString())
          .toList();
      final existing = prefs.getStringList(_completedToursKey) ?? const [];
      final merged = {...existing, ...list}.toList();
      await prefs.setStringList(_completedToursKey, merged);
    }
  }
}

/// Manages debounced offline-first auto-sync and interactive conflict resolution
/// on login.
class CloudSyncController extends Notifier<SyncStatus> {
  Timer? _debounce;
  bool _suppressAutoSync = false;

  @override
  SyncStatus build() {
    ref.onDispose(() {
      _debounce?.cancel();
    });

    ref.listen<ScheduleState>(scheduleProvider, (prev, next) {
      if (_suppressAutoSync) return;
      if (prev != null && prev.isLoading && !next.isLoading) return;
      _scheduleAutoPush();
    });

    ref.listen<SiyaqSettings>(settingsProvider, (prev, next) {
      if (_suppressAutoSync) return;
      if (prev != null &&
          (prev.themeMode != next.themeMode ||
              prev.languageCode != next.languageCode ||
              prev.calculationMethod != next.calculationMethod ||
              prev.isRamadanModeEnabled != next.isRamadanModeEnabled ||
              prev.confirmDeleteTasks != next.confirmDeleteTasks ||
              prev.autoShowWhatsNew != next.autoShowWhatsNew ||
              prev.activeAiProvider != next.activeAiProvider ||
              prev.manualActiveRoutineId != next.manualActiveRoutineId ||
              prev.calendarType != next.calendarType ||
              prev.hijriOffsetDays != next.hijriOffsetDays ||
              prev.hijriAutoAdjust != next.hijriAutoAdjust ||
              prev.notificationsEnabled != next.notificationsEnabled ||
              prev.prayerNotificationsEnabled != next.prayerNotificationsEnabled ||
              prev.taskStartNotificationsEnabled != next.taskStartNotificationsEnabled ||
              prev.taskEndConfirmationEnabled != next.taskEndConfirmationEnabled ||
              prev.reminderMinutesBefore != next.reminderMinutesBefore ||
              !listEquals(prev.reminderOffsetsMinutes, next.reminderOffsetsMinutes) ||
              prev.respectSleepQuietHours != next.respectSleepQuietHours ||
              prev.notificationSoundMode != next.notificationSoundMode ||
              prev.prayerSoundMode != next.prayerSoundMode ||
              prev.prayerAlertTimingMode != next.prayerAlertTimingMode ||
              prev.extraWorshipReminders != next.extraWorshipReminders ||
              prev.reducedEffectsMode != next.reducedEffectsMode ||
              !mapEquals(prev.providerModels, next.providerModels) ||
              prev.prayerConfigs != next.prayerConfigs)) {
        _scheduleAutoPush();
      }
    });

    ref.listen<UserProfile>(userProfileProvider, (prev, next) {
      if (_suppressAutoSync) return;
      if (prev != null &&
          next.isSignedIn &&
          (prev.displayName != next.displayName ||
              prev.bio != next.bio ||
              prev.avatarIndex != next.avatarIndex ||
              prev.customAvatarBase64 != next.customAvatarBase64)) {
        _scheduleAutoPush();
      }
    });

    ref.listen<List<Map<String, String>>>(aiChatProvider, (prev, next) {
      if (_suppressAutoSync) return;
      if (prev != null && prev.length != next.length) {
        _scheduleAutoPush();
      }
    });

    ref.listen<List<SideGoalItem>>(sideGoalsProvider, (prev, next) {
      if (_suppressAutoSync) return;
      if (prev != null && prev != next) {
        _scheduleAutoPush();
      }
    });

    // Silently restore existing Firebase session at app start if signed in
    Future.microtask(_restoreSessionIfSignedIn);
    return SyncStatus.guest;
  }

  Future<void> _restoreSessionIfSignedIn() async {
    final user = AuthService.currentUser;
    if (user == null) {
      state = SyncStatus.guest;
      return;
    }

    await ref.read(userProfileProvider.notifier).setSignedInAccount(
          uid: user.uid,
          email: user.email,
          displayName: user.displayName,
        );
    await pullSilentlyOnStartup(user.uid);
  }

  Future<void> pullSilentlyOnStartup(String uid) async {
    if (!FirebaseBootstrap.isReady) return;
    _suppressAutoSync = true;
    state = SyncStatus.syncing;
    ref.read(userProfileProvider.notifier).setSyncStatus(SyncStatus.syncing);
    try {
      final snap = await CloudSyncService.fetchCloudSnapshot(uid);
      if (snap.exists) {
        final localSchedule = ref.read(scheduleProvider);
        final mergedTasks =
            CloudSyncService.mergeTasks(localSchedule.allTasks, snap.tasks);
        final mergedTemplates = CloudSyncService.mergeTemplates(
          localSchedule.templates,
          snap.templates,
        );
        final mergedSpecialDays = CloudSyncService.mergeSpecialDays(
          localSchedule.specialDays,
          snap.specialDays,
        );
        final mergedCompletions = CloudSyncService.mergeTaskCompletions(
          localSchedule.taskCompletions,
          snap.taskCompletions,
        );
        await ref
            .read(scheduleProvider.notifier)
            .replaceFromSync(
              mergedTasks,
              mergedTemplates,
              weeklyProfiles: snap.weeklyProfiles,
              specialDays: mergedSpecialDays,
              taskCompletions: mergedCompletions,
            );
        final mergedChat = CloudSyncService.mergeAiChat(
          ref.read(aiChatProvider),
          snap.aiChatMessages,
        );
        await ref.read(aiChatProvider.notifier).replaceFromSync(mergedChat);
        final mergedGoals = CloudSyncService.mergeSideGoals(
          ref.read(sideGoalsProvider),
          snap.sideGoals,
        );
        await ref.read(sideGoalsProvider.notifier).replaceAll(mergedGoals);
        await _applyUserMetaFromCloud(snap.userDoc);
      } else {
        await pushNow();
      }
      state = SyncStatus.synced;
      await ref.read(userProfileProvider.notifier).markSyncedNow();
    } catch (e) {
      debugPrint('Startup sync error: $e');
      state = SyncStatus.offline;
      ref.read(userProfileProvider.notifier).setSyncStatus(SyncStatus.offline);
    } finally {
      _suppressAutoSync = false;
    }
  }

  /// Complete interactive sign-in reconciliation with 3-choice conflict dialog
  /// whenever both device and cloud already contain schedule data.
  Future<void> reconcileAfterSignIn(BuildContext context, User user) async {
    _suppressAutoSync = true;
    state = SyncStatus.syncing;
    await ref.read(userProfileProvider.notifier).setSignedInAccount(
          uid: user.uid,
          email: user.email,
          displayName: user.displayName,
        );

    try {
      final snap = await CloudSyncService.fetchCloudSnapshot(user.uid);
      final localSchedule = ref.read(scheduleProvider);
      final localTotal = localSchedule.allTasks.length +
          localSchedule.templates.length +
          localSchedule.specialDays.length;
      final cloudTotal = snap.tasks.length +
          snap.templates.length +
          snap.specialDays.length;

      if (!snap.exists) {
        // Brand-new cloud account -> upload guest profile, settings, and schedules
        await pushNow();
      } else if (cloudTotal == 0) {
        // Existing account with saved profile/settings even if 0 schedules:
        // preserve cloud profile/avatar/photo/bio before pushing any local schedules
        await _applyUserMetaFromCloud(snap.userDoc);
        if (snap.aiChatMessages.isNotEmpty) {
          final mergedChat = CloudSyncService.mergeAiChat(
            ref.read(aiChatProvider),
            snap.aiChatMessages,
          );
          await ref.read(aiChatProvider.notifier).replaceFromSync(mergedChat);
        }
        if (snap.sideGoals.isNotEmpty) {
          final mergedGoals = CloudSyncService.mergeSideGoals(
            ref.read(sideGoalsProvider),
            snap.sideGoals,
          );
          await ref.read(sideGoalsProvider.notifier).replaceAll(mergedGoals);
        }
        if (localTotal > 0 ||
            ref.read(aiChatProvider).isNotEmpty ||
            ref.read(sideGoalsProvider).isNotEmpty) {
          await pushNow();
        }
      } else if (localTotal == 0) {
        // Device has 0 schedules -> download cloud schedules & profile
        await ref
            .read(scheduleProvider.notifier)
            .replaceFromSync(
              snap.tasks,
              snap.templates,
              weeklyProfiles: snap.weeklyProfiles,
              specialDays: snap.specialDays,
              taskCompletions: snap.taskCompletions,
            );
        if (snap.aiChatMessages.isNotEmpty) {
          final mergedChat = CloudSyncService.mergeAiChat(
            ref.read(aiChatProvider),
            snap.aiChatMessages,
          );
          await ref.read(aiChatProvider.notifier).replaceFromSync(mergedChat);
        }
        await _applyUserMetaFromCloud(snap.userDoc);
      } else {
        // Both local device & cloud account contain data -> ask user
        CloudSyncResolution choice = CloudSyncResolution.mergeBoth;
        if (context.mounted) {
          choice = await SyncConflictDialog.show(
            context,
            localCount: localTotal,
            cloudCount: cloudTotal,
          );
        }
        switch (choice) {
          case CloudSyncResolution.mergeBoth:
            final mergedTasks = CloudSyncService.mergeTasks(
              localSchedule.allTasks,
              snap.tasks,
            );
            final mergedTemplates = CloudSyncService.mergeTemplates(
              localSchedule.templates,
              snap.templates,
            );
            final mergedSpecialDays = CloudSyncService.mergeSpecialDays(
              localSchedule.specialDays,
              snap.specialDays,
            );
            final mergedCompletions = CloudSyncService.mergeTaskCompletions(
              localSchedule.taskCompletions,
              snap.taskCompletions,
            );
            await ref
                .read(scheduleProvider.notifier)
                .replaceFromSync(
                  mergedTasks,
                  mergedTemplates,
                  weeklyProfiles: snap.weeklyProfiles,
                  specialDays: mergedSpecialDays,
                  taskCompletions: mergedCompletions,
                );
            final mergedChat = CloudSyncService.mergeAiChat(
              ref.read(aiChatProvider),
              snap.aiChatMessages,
            );
            await ref.read(aiChatProvider.notifier).replaceFromSync(mergedChat);
            final mergedGoals = CloudSyncService.mergeSideGoals(
              ref.read(sideGoalsProvider),
              snap.sideGoals,
            );
            await ref.read(sideGoalsProvider.notifier).replaceAll(mergedGoals);
            await _applyUserMetaFromCloud(snap.userDoc);
            await pushNow();
            break;
          case CloudSyncResolution.useCloud:
            await ref
                .read(scheduleProvider.notifier)
                .replaceFromSync(
                  snap.tasks,
                  snap.templates,
                  weeklyProfiles: snap.weeklyProfiles,
                  specialDays: snap.specialDays,
                  taskCompletions: snap.taskCompletions,
                );
            await ref
                .read(aiChatProvider.notifier)
                .replaceFromSync(snap.aiChatMessages);
            await ref
                .read(sideGoalsProvider.notifier)
                .replaceAll(snap.sideGoals);
            await _applyUserMetaFromCloud(snap.userDoc);
            break;
          case CloudSyncResolution.useLocal:
            await pushNow();
            break;
        }
      }

      state = SyncStatus.synced;
      await ref.read(userProfileProvider.notifier).markSyncedNow();
    } catch (e) {
      debugPrint('reconcileAfterSignIn error: $e');
      state = SyncStatus.offline;
      ref.read(userProfileProvider.notifier).setSyncStatus(SyncStatus.offline);
    } finally {
      _suppressAutoSync = false;
    }
  }

  Future<void> _applyUserMetaFromCloud(Map<String, dynamic>? uDoc) async {
    if (uDoc == null) return;
    if (uDoc['settings'] is Map) {
      await ref.read(settingsProvider.notifier).applySyncedSettings(
            Map<String, dynamic>.from(uDoc['settings'] as Map),
          );
    }
    if (uDoc['tourState'] is Map) {
      await CloudSyncService.applyCloudTourState(
        Map<String, dynamic>.from(uDoc['tourState'] as Map),
      );
    }
    await ref.read(userProfileProvider.notifier).applyCloudProfile(
          displayName: uDoc['displayName'] as String?,
          email: uDoc['email'] as String?,
          bio: uDoc['bio'] as String?,
          hasBioField: uDoc.containsKey('bio'),
          avatarIndex: (uDoc['avatarIndex'] as num?)?.toInt(),
          customAvatarBase64: uDoc['customAvatarBase64'] as String?,
          hasCustomAvatarField: uDoc.containsKey('customAvatarBase64'),
        );
  }

  void _scheduleAutoPush() {
    final user = AuthService.currentUser;
    if (user == null || !FirebaseBootstrap.isReady) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 900), pushNow);
  }

  Future<void> pushNow() async {
    final user = AuthService.currentUser;
    if (user == null || !FirebaseBootstrap.isReady) return;

    state = SyncStatus.syncing;
    ref.read(userProfileProvider.notifier).setSyncStatus(SyncStatus.syncing);
    try {
      await CloudSyncService.pushAllToCloud(
        uid: user.uid,
        profile: ref.read(userProfileProvider),
        settings: ref.read(settingsProvider),
        tasks: ref.read(scheduleProvider).allTasks,
        templates: ref.read(scheduleProvider).templates,
        weeklyProfiles: ref.read(scheduleProvider).weeklyProfiles,
        specialDays: ref.read(scheduleProvider).specialDays,
        taskCompletions: ref.read(scheduleProvider).taskCompletions,
        aiChatMessages: ref.read(aiChatProvider),
        sideGoals: ref.read(sideGoalsProvider),
      );
      state = SyncStatus.synced;
      await ref.read(userProfileProvider.notifier).markSyncedNow();
    } catch (e) {
      debugPrint('pushNow error: $e');
      state = SyncStatus.offline;
      ref.read(userProfileProvider.notifier).setSyncStatus(SyncStatus.offline);
    }
  }

  Future<void> signOutAndIsolate() async {
    _debounce?.cancel();
    _suppressAutoSync = true;
    try {
      await AuthService.signOut();
      await ref.read(scheduleProvider.notifier).clearLocalForSignOut();
      await ref.read(aiChatProvider.notifier).clearLocalForSignOut();
      await ref.read(sideGoalsProvider.notifier).replaceAll(const []);
      await ref.read(userProfileProvider.notifier).clearAccountOnSignOut();
      state = SyncStatus.guest;
    } finally {
      _suppressAutoSync = false;
    }
  }

  Future<void> deleteAccountAndReset() async {
    _debounce?.cancel();
    _suppressAutoSync = true;
    try {
      await AuthService.deleteAccountAndCloudData();
      await ref.read(scheduleProvider.notifier).clearLocalForSignOut();
      await ref.read(aiChatProvider.notifier).clearLocalForSignOut();
      await ref.read(sideGoalsProvider.notifier).replaceAll(const []);
      await ref.read(userProfileProvider.notifier).clearAccountOnSignOut();
      state = SyncStatus.guest;
    } finally {
      _suppressAutoSync = false;
    }
  }
}

final cloudSyncProvider =
    NotifierProvider<CloudSyncController, SyncStatus>(CloudSyncController.new);
