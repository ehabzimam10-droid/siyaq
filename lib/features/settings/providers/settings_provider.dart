import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/models/prayer_config.dart';
import '../../../core/models/worship_reminder.dart';
import '../../../core/services/hijri_calendar_service.dart';

class SiyaqSettings {
  final String geminiApiKey;
  final String openaiApiKey;
  final Map<String, String> apiKeys;
  final String activeAiProvider; // 'gemini', 'openai', 'claude', 'grok', 'groq', 'deepseek', 'mistral', 'openrouter', 'cohere', 'together', 'custom'
  final Map<String, String> providerModels;
  final Map<String, String> customEndpoints;
  final Map<String, PrayerConfig> prayerConfigs; // Map of prayer name to its config
  final bool isRamadanModeEnabled; // Automatically activates ramadan template if true and we are in ramadan
  final String themeMode; // 'system', 'light', 'dark'
  final String calculationMethod; // Makkah, MWL, Egyptian, ISNA, Karachi, UAE, Kuwait, Qatar, Singapore, AlAdhanDirect
  final bool confirmDeleteTasks; // إظهار تنبيه تأكيد الحذف
  final String languageCode; // 'ar' | 'en'
  final bool autoShowWhatsNew;
  final String? manualActiveRoutineId;
  final String calendarType; // 'gregorian' | 'hijri' | 'both'
  final int hijriOffsetDays; // -2 .. +2
  final bool hijriAutoAdjust;
  // Notification & reminder preferences
  final bool notificationsEnabled;
  final bool prayerNotificationsEnabled;
  final bool taskStartNotificationsEnabled;
  final bool taskEndConfirmationEnabled;
  final int reminderMinutesBefore; // Legacy single offset (synced for backwards compat)
  final List<int> reminderOffsetsMinutes; // Multi-reminders e.g. [5, 10, 7]
  final bool respectSleepQuietHours;
  final String notificationSoundMode; // 'default' | 'silent' | 'custom'
  final String prayerSoundMode; // 'adhan_classic' | 'adhan_melodic' | 'same' | 'custom'
  final String prayerAlertTimingMode; // 'actual' | 'configured' | 'both'
  final List<WorshipReminder> extraWorshipReminders;
  final bool reducedEffectsMode; // Lightweight glass mode for older/weaker devices
  // Device-local only (never synced to cloud)
  final String? customSoundUri;
  final String? customSoundName;
  final String? customPrayerSoundUri;
  final String? customPrayerSoundName;

  SiyaqSettings({
    required this.geminiApiKey,
    required this.openaiApiKey,
    this.apiKeys = const {},
    this.activeAiProvider = 'gemini',
    this.providerModels = const {},
    this.customEndpoints = const {},
    required this.prayerConfigs,
    this.isRamadanModeEnabled = false,
    this.themeMode = 'system',
    this.calculationMethod = 'Makkah',
    this.confirmDeleteTasks = true,
    this.languageCode = 'ar',
    this.autoShowWhatsNew = true,
    this.manualActiveRoutineId,
    this.calendarType = 'both',
    this.hijriOffsetDays = 0,
    this.hijriAutoAdjust = true,
    this.notificationsEnabled = true,
    this.prayerNotificationsEnabled = true,
    this.taskStartNotificationsEnabled = true,
    this.taskEndConfirmationEnabled = true,
    this.reminderMinutesBefore = 10,
    this.reminderOffsetsMinutes = const [10],
    this.respectSleepQuietHours = true,
    this.notificationSoundMode = 'default',
    this.prayerSoundMode = 'adhan_classic',
    this.prayerAlertTimingMode = 'actual',
    List<WorshipReminder>? extraWorshipReminders,
    this.reducedEffectsMode = false,
    this.customSoundUri,
    this.customSoundName,
    this.customPrayerSoundUri,
    this.customPrayerSoundName,
  }) : extraWorshipReminders =
            extraWorshipReminders ?? WorshipReminder.defaultPresets();

  String get activeApiKey {
    if (apiKeys.containsKey(activeAiProvider) && apiKeys[activeAiProvider]!.isNotEmpty) {
      return apiKeys[activeAiProvider]!;
    }
    if (activeAiProvider == 'gemini') return geminiApiKey;
    if (activeAiProvider == 'openai') return openaiApiKey;
    return '';
  }

  String get activeModel {
    if (providerModels.containsKey(activeAiProvider) && providerModels[activeAiProvider]!.isNotEmpty) {
      return providerModels[activeAiProvider]!;
    }
    switch (activeAiProvider) {
      case 'gemini':
        return 'gemini-3.7-flash';
      case 'openai':
        return 'gpt-5.6-sol';
      case 'claude':
        return 'claude-3-7-sonnet';
      case 'grok':
      case 'xai':
        return 'grok-4.6';
      case 'groq':
        return 'llama-3.3-70b-versatile';
      case 'deepseek':
        return 'deepseek-chat';
      case 'mistral':
        return 'mistral-large-latest';
      case 'openrouter':
        return 'google/gemini-3.7-flash';
      case 'cohere':
        return 'command-r-plus-08-2024';
      case 'together':
        return 'deepseek-ai/DeepSeek-R1';
      case 'custom':
        return 'llama3.3';
      default:
        return 'gemini-3.7-flash';
    }
  }

  SiyaqSettings copyWith({
    String? geminiApiKey,
    String? openaiApiKey,
    Map<String, String>? apiKeys,
    String? activeAiProvider,
    Map<String, String>? providerModels,
    Map<String, String>? customEndpoints,
    Map<String, PrayerConfig>? prayerConfigs,
    bool? isRamadanModeEnabled,
    String? themeMode,
    String? calculationMethod,
    bool? confirmDeleteTasks,
    String? languageCode,
    bool? autoShowWhatsNew,
    String? manualActiveRoutineId,
    bool clearManualActiveRoutineId = false,
    String? calendarType,
    int? hijriOffsetDays,
    bool? hijriAutoAdjust,
    bool? notificationsEnabled,
    bool? prayerNotificationsEnabled,
    bool? taskStartNotificationsEnabled,
    bool? taskEndConfirmationEnabled,
    int? reminderMinutesBefore,
    List<int>? reminderOffsetsMinutes,
    bool? respectSleepQuietHours,
    String? notificationSoundMode,
    String? prayerSoundMode,
    String? prayerAlertTimingMode,
    List<WorshipReminder>? extraWorshipReminders,
    bool? reducedEffectsMode,
    String? customSoundUri,
    String? customSoundName,
    bool clearCustomSound = false,
    String? customPrayerSoundUri,
    String? customPrayerSoundName,
    bool clearCustomPrayerSound = false,
  }) {
    return SiyaqSettings(
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      openaiApiKey: openaiApiKey ?? this.openaiApiKey,
      apiKeys: apiKeys ?? this.apiKeys,
      activeAiProvider: activeAiProvider ?? this.activeAiProvider,
      providerModels: providerModels ?? this.providerModels,
      customEndpoints: customEndpoints ?? this.customEndpoints,
      prayerConfigs: prayerConfigs ?? this.prayerConfigs,
      isRamadanModeEnabled: isRamadanModeEnabled ?? this.isRamadanModeEnabled,
      themeMode: themeMode ?? this.themeMode,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      confirmDeleteTasks: confirmDeleteTasks ?? this.confirmDeleteTasks,
      languageCode: languageCode ?? this.languageCode,
      autoShowWhatsNew: autoShowWhatsNew ?? this.autoShowWhatsNew,
      manualActiveRoutineId: clearManualActiveRoutineId
          ? null
          : (manualActiveRoutineId ?? this.manualActiveRoutineId),
      calendarType: calendarType ?? this.calendarType,
      hijriOffsetDays: hijriOffsetDays ?? this.hijriOffsetDays,
      hijriAutoAdjust: hijriAutoAdjust ?? this.hijriAutoAdjust,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      prayerNotificationsEnabled:
          prayerNotificationsEnabled ?? this.prayerNotificationsEnabled,
      taskStartNotificationsEnabled:
          taskStartNotificationsEnabled ?? this.taskStartNotificationsEnabled,
      taskEndConfirmationEnabled:
          taskEndConfirmationEnabled ?? this.taskEndConfirmationEnabled,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      reminderOffsetsMinutes:
          reminderOffsetsMinutes ?? this.reminderOffsetsMinutes,
      respectSleepQuietHours:
          respectSleepQuietHours ?? this.respectSleepQuietHours,
      notificationSoundMode:
          notificationSoundMode ?? this.notificationSoundMode,
      prayerSoundMode: prayerSoundMode ?? this.prayerSoundMode,
      prayerAlertTimingMode:
          prayerAlertTimingMode ?? this.prayerAlertTimingMode,
      extraWorshipReminders:
          extraWorshipReminders ?? this.extraWorshipReminders,
      reducedEffectsMode: reducedEffectsMode ?? this.reducedEffectsMode,
      customSoundUri:
          clearCustomSound ? null : (customSoundUri ?? this.customSoundUri),
      customSoundName:
          clearCustomSound ? null : (customSoundName ?? this.customSoundName),
      customPrayerSoundUri: clearCustomPrayerSound
          ? null
          : (customPrayerSoundUri ?? this.customPrayerSoundUri),
      customPrayerSoundName: clearCustomPrayerSound
          ? null
          : (customPrayerSoundName ?? this.customPrayerSoundName),
    );
  }

  /// Exports ONLY non-secret user preferences for cloud sync.
  /// Strictly excludes `geminiApiKey`, `openaiApiKey`, `apiKeys`, and `customEndpoints`.
  Map<String, dynamic> toSyncMap() {
    final safeProvider = activeAiProvider.length <= 50 ? activeAiProvider : 'gemini';
    final safeModels = <String, String>{
      for (final e in providerModels.entries.take(20))
        if (e.key.length <= 50 && e.value.length <= 200) e.key: e.value,
    };
    return {
      'activeAiProvider': safeProvider,
      'providerModels': safeModels,
      'prayerConfigs': prayerConfigs.map((k, v) => MapEntry(k, v.toJson())),
      'isRamadanModeEnabled': isRamadanModeEnabled,
      'themeMode': themeMode,
      'calculationMethod': calculationMethod,
      'confirmDeleteTasks': confirmDeleteTasks,
      'languageCode': languageCode,
      'autoShowWhatsNew': autoShowWhatsNew,
      'manualActiveRoutineId': manualActiveRoutineId,
      'calendarType': calendarType,
      'hijriOffsetDays': hijriOffsetDays.clamp(-2, 2),
      'hijriAutoAdjust': hijriAutoAdjust,
      'notificationsEnabled': notificationsEnabled,
      'prayerNotificationsEnabled': prayerNotificationsEnabled,
      'taskStartNotificationsEnabled': taskStartNotificationsEnabled,
      'taskEndConfirmationEnabled': taskEndConfirmationEnabled,
      'reminderMinutesBefore': reminderMinutesBefore.clamp(0, 60),
      'reminderOffsetsMinutes': reminderOffsetsMinutes
          .where((m) => m >= 1 && m <= 120)
          .take(10)
          .toList(),
      'respectSleepQuietHours': respectSleepQuietHours,
      'notificationSoundMode': notificationSoundMode,
      'prayerSoundMode': prayerSoundMode,
      'prayerAlertTimingMode': prayerAlertTimingMode,
      'extraWorshipReminders':
          extraWorshipReminders.take(15).map((e) => e.toJson()).toList(),
      'reducedEffectsMode': reducedEffectsMode,
    };
  }
}

class SettingsNotifier extends Notifier<SiyaqSettings> {
  static const String _geminiKey = 'setting_gemini_key';
  static const String _openaiKey = 'setting_openai_key';
  static const String _apiKeysMapKey = 'setting_api_keys_map';
  static const String _activeAiProviderKey = 'setting_active_ai_provider';
  static const String _providerModelsKey = 'setting_provider_models';
  static const String _customEndpointsKey = 'setting_custom_endpoints';
  static const String _prayerConfigsKey = 'setting_prayer_configs';
  static const String _ramadanModeKey = 'setting_ramadan_mode';
  static const String _themeModeKey = 'setting_theme_mode';
  static const String _calcMethodKey = 'setting_calc_method';
  static const String _confirmDeleteTasksKey = 'setting_confirm_delete_tasks';
  static const String _languageCodeKey = 'setting_language_code';
  static const String _autoShowWhatsNewKey = 'setting_auto_show_whats_new';
  static const String _manualActiveRoutineKey = 'setting_manual_active_routine_id';
  static const String _calendarTypeKey = 'setting_calendar_type';
  static const String _hijriOffsetKey = 'setting_hijri_offset_days';
  static const String _hijriAutoAdjustKey = 'setting_hijri_auto_adjust';
  static const String _notifEnabledKey = 'setting_notifications_enabled';
  static const String _prayerNotifEnabledKey = 'setting_prayer_notif_enabled';
  static const String _taskStartNotifKey = 'setting_task_start_notif_enabled';
  static const String _taskEndConfirmNotifKey = 'setting_task_end_confirm_enabled';
  static const String _reminderMinutesKey = 'setting_reminder_minutes_before';
  static const String _reminderOffsetsKey = 'setting_reminder_offsets_minutes';
  static const String _respectSleepQuietKey = 'setting_respect_sleep_quiet';
  static const String _notifSoundModeKey = 'setting_notif_sound_mode';
  static const String _prayerSoundModeKey = 'setting_prayer_sound_mode';
  static const String _prayerAlertTimingKey = 'setting_prayer_alert_timing';
  static const String _extraWorshipKey = 'setting_extra_worship_reminders_v1';
  static const String _reducedEffectsKey = 'setting_reduced_effects_mode';
  static const String _customSoundUriKey = 'setting_custom_sound_uri';
  static const String _customSoundNameKey = 'setting_custom_sound_name';
  static const String _customPrayerSoundUriKey = 'setting_custom_prayer_sound_uri';
  static const String _customPrayerSoundNameKey = 'setting_custom_prayer_sound_name';

  @override
  SiyaqSettings build() {
    final defaultConfigs = {
      'Fajr': PrayerConfig(prayerName: 'Fajr', minutesOffsetFromAdhan: 0, durationMinutes: 20),
      'Dhuhr': PrayerConfig(prayerName: 'Dhuhr', minutesOffsetFromAdhan: 0, durationMinutes: 20),
      'Asr': PrayerConfig(prayerName: 'Asr', minutesOffsetFromAdhan: 0, durationMinutes: 20),
      'Maghrib': PrayerConfig(prayerName: 'Maghrib', minutesOffsetFromAdhan: 0, durationMinutes: 15),
      'Isha': PrayerConfig(prayerName: 'Isha', minutesOffsetFromAdhan: 0, durationMinutes: 25),
    };

    _loadSettings();
    return SiyaqSettings(
      geminiApiKey: '',
      openaiApiKey: '',
      apiKeys: const {},
      activeAiProvider: 'gemini',
      providerModels: const {},
      customEndpoints: const {},
      prayerConfigs: defaultConfigs,
      themeMode: 'system',
      calculationMethod: 'Makkah',
      confirmDeleteTasks: true,
      languageCode: 'ar',
      autoShowWhatsNew: true,
    );
  }

  Future<void> _loadSettings() async {
    await HijriCalendarService.loadCalibration();
    final prefs = await SharedPreferences.getInstance();
    
    // Load prayer configs
    final String? configsJsonStr = prefs.getString(_prayerConfigsKey);
    Map<String, PrayerConfig> configs = state.prayerConfigs;
    if (configsJsonStr != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(configsJsonStr);
        configs = decoded.map((key, value) => MapEntry(key, PrayerConfig.fromJson(value)));
      } catch (e) {
        // Fallback to default if error
      }
    }

    // Load API Keys Map
    Map<String, String> loadedApiKeys = {};
    final String? apiKeysJson = prefs.getString(_apiKeysMapKey);
    if (apiKeysJson != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(apiKeysJson);
        loadedApiKeys = decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {}
    }

    final geminiK = prefs.getString(_geminiKey) ?? '';
    final openaiK = prefs.getString(_openaiKey) ?? '';
    if (geminiK.isNotEmpty && !loadedApiKeys.containsKey('gemini')) loadedApiKeys['gemini'] = geminiK;
    if (openaiK.isNotEmpty && !loadedApiKeys.containsKey('openai')) loadedApiKeys['openai'] = openaiK;

    // Load Provider Models
    Map<String, String> loadedModels = {};
    final String? modelsJson = prefs.getString(_providerModelsKey);
    if (modelsJson != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(modelsJson);
        loadedModels = decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {}
    }

    // Load Custom Endpoints
    Map<String, String> loadedEndpoints = {};
    final String? endpointsJson = prefs.getString(_customEndpointsKey);
    if (endpointsJson != null) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(endpointsJson);
        loadedEndpoints = decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {}
    }

    final legacyReminder = (prefs.getInt(_reminderMinutesKey) ?? 10).clamp(0, 60);
    List<int> loadedOffsets = legacyReminder > 0 ? [legacyReminder] : const [];
    final rawOffsets = prefs.getString(_reminderOffsetsKey);
    if (rawOffsets != null && rawOffsets.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawOffsets) as List<dynamic>;
        loadedOffsets = decoded
            .map((e) => int.tryParse('$e') ?? 0)
            .where((m) => m >= 1 && m <= 120)
            .toSet()
            .toList()
          ..sort();
      } catch (_) {}
    }

    List<WorshipReminder> loadedWorship = WorshipReminder.defaultPresets();
    final rawWorship = prefs.getString(_extraWorshipKey);
    if (rawWorship != null && rawWorship.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawWorship) as List<dynamic>;
        final parsed = decoded
            .whereType<Map>()
            .map((e) => WorshipReminder.fromJson(Map<String, dynamic>.from(e)))
            .where((w) => w.id.isNotEmpty && w.title.isNotEmpty)
            .take(15)
            .toList();
        if (parsed.isNotEmpty) loadedWorship = parsed;
      } catch (_) {}
    }

    state = SiyaqSettings(
      geminiApiKey: geminiK,
      openaiApiKey: openaiK,
      apiKeys: loadedApiKeys,
      activeAiProvider: prefs.getString(_activeAiProviderKey) ?? 'gemini',
      providerModels: loadedModels,
      customEndpoints: loadedEndpoints,
      prayerConfigs: configs,
      isRamadanModeEnabled: prefs.getBool(_ramadanModeKey) ?? false,
      themeMode: prefs.getString(_themeModeKey) ?? prefs.getString('theme_mode') ?? 'system',
      calculationMethod: prefs.getString(_calcMethodKey) ?? 'Makkah',
      confirmDeleteTasks: prefs.getBool(_confirmDeleteTasksKey) ?? true,
      languageCode: prefs.getString(_languageCodeKey) ?? 'ar',
      autoShowWhatsNew: prefs.getBool(_autoShowWhatsNewKey) ?? true,
      manualActiveRoutineId: prefs.getString(_manualActiveRoutineKey),
      calendarType: prefs.getString(_calendarTypeKey) ?? 'both',
      hijriOffsetDays: (prefs.getInt(_hijriOffsetKey) ?? 0).clamp(-2, 2),
      hijriAutoAdjust: prefs.getBool(_hijriAutoAdjustKey) ?? true,
      notificationsEnabled: prefs.getBool(_notifEnabledKey) ?? true,
      prayerNotificationsEnabled: prefs.getBool(_prayerNotifEnabledKey) ?? true,
      taskStartNotificationsEnabled: prefs.getBool(_taskStartNotifKey) ?? true,
      taskEndConfirmationEnabled: prefs.getBool(_taskEndConfirmNotifKey) ?? true,
      reminderMinutesBefore: legacyReminder,
      reminderOffsetsMinutes: loadedOffsets,
      respectSleepQuietHours: prefs.getBool(_respectSleepQuietKey) ?? true,
      notificationSoundMode: prefs.getString(_notifSoundModeKey) ?? 'default',
      prayerSoundMode: prefs.getString(_prayerSoundModeKey) ?? 'adhan_classic',
      prayerAlertTimingMode:
          prefs.getString(_prayerAlertTimingKey) ?? 'actual',
      extraWorshipReminders: loadedWorship,
      reducedEffectsMode: prefs.getBool(_reducedEffectsKey) ?? false,
      customSoundUri: prefs.getString(_customSoundUriKey),
      customSoundName: prefs.getString(_customSoundNameKey),
      customPrayerSoundUri: prefs.getString(_customPrayerSoundUriKey),
      customPrayerSoundName: prefs.getString(_customPrayerSoundNameKey),
    );
  }

  Future<void> setProviderApiKey(String provider, String key) async {
    final newMap = Map<String, String>.from(state.apiKeys);
    newMap[provider] = key;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeysMapKey, jsonEncode(newMap));
    if (provider == 'gemini') await prefs.setString(_geminiKey, key);
    if (provider == 'openai') await prefs.setString(_openaiKey, key);

    state = state.copyWith(
      apiKeys: newMap,
      geminiApiKey: provider == 'gemini' ? key : state.geminiApiKey,
      openaiApiKey: provider == 'openai' ? key : state.openaiApiKey,
    );
  }

  Future<void> setActiveAiProvider(String provider) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeAiProviderKey, provider);
    state = state.copyWith(activeAiProvider: provider);
  }

  Future<void> setProviderModel(String provider, String model) async {
    final newMap = Map<String, String>.from(state.providerModels);
    newMap[provider] = model;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_providerModelsKey, jsonEncode(newMap));
    state = state.copyWith(providerModels: newMap);
  }

  Future<void> setCustomEndpoint(String provider, String endpoint) async {
    final newMap = Map<String, String>.from(state.customEndpoints);
    newMap[provider] = endpoint;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_customEndpointsKey, jsonEncode(newMap));
    state = state.copyWith(customEndpoints: newMap);
  }

  Future<void> setCalculationMethod(String method) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_calcMethodKey, method);
    state = state.copyWith(calculationMethod: method);
  }

  Future<void> setConfirmDeleteTasks(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_confirmDeleteTasksKey, value);
    state = state.copyWith(confirmDeleteTasks: value);
  }

  Future<void> setGeminiApiKey(String key) async {
    await setProviderApiKey('gemini', key);
  }

  Future<void> setOpenaiApiKey(String key) async {
    await setProviderApiKey('openai', key);
  }

  Future<void> updatePrayerConfig(PrayerConfig config) async {
    final newConfigs = Map<String, PrayerConfig>.from(state.prayerConfigs);
    newConfigs[config.prayerName] = config;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prayerConfigsKey, jsonEncode(
      newConfigs.map((key, value) => MapEntry(key, value.toJson()))
    ));
    
    state = state.copyWith(prayerConfigs: newConfigs);
  }

  Future<void> setRamadanMode(bool isEnabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_ramadanModeKey, isEnabled);
    state = state.copyWith(isRamadanModeEnabled: isEnabled);
  }

  Future<void> setThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setLanguageCode(String code) async {
    final normalized = code == 'en' ? 'en' : 'ar';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageCodeKey, normalized);
    state = state.copyWith(languageCode: normalized);
  }

  Future<void> setAutoShowWhatsNew(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoShowWhatsNewKey, value);
    state = state.copyWith(autoShowWhatsNew: value);
  }

  Future<void> setManualActiveRoutineId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null || id.isEmpty) {
      await prefs.remove(_manualActiveRoutineKey);
      state = state.copyWith(clearManualActiveRoutineId: true);
    } else {
      await prefs.setString(_manualActiveRoutineKey, id);
      state = state.copyWith(manualActiveRoutineId: id);
    }
  }

  Future<void> setCalendarType(String type) async {
    final normalized = (type == 'hijri' || type == 'gregorian' || type == 'both')
        ? type
        : 'both';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_calendarTypeKey, normalized);
    state = state.copyWith(calendarType: normalized);
  }

  Future<void> setHijriOffsetDays(int days) async {
    final clamped = days.clamp(-2, 2);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_hijriOffsetKey, clamped);
    state = state.copyWith(hijriOffsetDays: clamped);
  }

  Future<void> setHijriAutoAdjust(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hijriAutoAdjustKey, enabled);
    state = state.copyWith(hijriAutoAdjust: enabled);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifEnabledKey, enabled);
    state = state.copyWith(notificationsEnabled: enabled);
  }

  Future<void> setPrayerNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prayerNotifEnabledKey, enabled);
    state = state.copyWith(prayerNotificationsEnabled: enabled);
  }

  Future<void> setTaskStartNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_taskStartNotifKey, enabled);
    state = state.copyWith(taskStartNotificationsEnabled: enabled);
  }

  Future<void> setTaskEndConfirmationEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_taskEndConfirmNotifKey, enabled);
    state = state.copyWith(taskEndConfirmationEnabled: enabled);
  }

  Future<void> setReminderMinutesBefore(int minutes) async {
    final clamped = minutes.clamp(0, 60);
    final offsets = clamped > 0 ? [clamped] : <int>[];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_reminderMinutesKey, clamped);
    await prefs.setString(_reminderOffsetsKey, jsonEncode(offsets));
    state = state.copyWith(
      reminderMinutesBefore: clamped,
      reminderOffsetsMinutes: offsets,
    );
  }

  Future<void> setReminderOffsetsMinutes(List<int> offsets) async {
    final clean = offsets
        .where((m) => m >= 1 && m <= 120)
        .toSet()
        .toList()
      ..sort();
    final capped = clean.take(10).toList();
    final primary = capped.isEmpty ? 0 : capped.first.clamp(0, 60);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_reminderOffsetsKey, jsonEncode(capped));
    await prefs.setInt(_reminderMinutesKey, primary);
    state = state.copyWith(
      reminderOffsetsMinutes: capped,
      reminderMinutesBefore: primary,
    );
  }

  Future<void> toggleReminderOffset(int minutes) async {
    if (minutes <= 0) {
      await setReminderOffsetsMinutes(const []);
      return;
    }
    final next = Set<int>.from(state.reminderOffsetsMinutes);
    if (next.contains(minutes)) {
      next.remove(minutes);
    } else if (next.length < 10) {
      next.add(minutes);
    }
    await setReminderOffsetsMinutes(next.toList());
  }

  Future<void> setReducedEffectsMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reducedEffectsKey, enabled);
    state = state.copyWith(reducedEffectsMode: enabled);
  }

  Future<void> setRespectSleepQuietHours(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_respectSleepQuietKey, enabled);
    state = state.copyWith(respectSleepQuietHours: enabled);
  }

  Future<void> setNotificationSoundMode(String mode) async {
    final normalized = (mode == 'default' || mode == 'silent' || mode == 'custom')
        ? mode
        : 'default';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_notifSoundModeKey, normalized);
    state = state.copyWith(notificationSoundMode: normalized);
  }

  Future<void> setCustomNotificationSound({
    required String? uri,
    required String? name,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (uri == null || uri.isEmpty) {
      await prefs.remove(_customSoundUriKey);
      await prefs.remove(_customSoundNameKey);
      await prefs.setString(_notifSoundModeKey, 'default');
      state = state.copyWith(
        clearCustomSound: true,
        notificationSoundMode: 'default',
      );
    } else {
      await prefs.setString(_customSoundUriKey, uri);
      await prefs.setString(_customSoundNameKey, name ?? 'صوت مخصص');
      await prefs.setString(_notifSoundModeKey, 'custom');
      state = state.copyWith(
        customSoundUri: uri,
        customSoundName: name ?? 'صوت مخصص',
        notificationSoundMode: 'custom',
      );
    }
  }

  Future<void> setPrayerSoundMode(String mode) async {
    const allowed = {'adhan_classic', 'adhan_melodic', 'same', 'custom'};
    final normalized = allowed.contains(mode) ? mode : 'adhan_classic';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prayerSoundModeKey, normalized);
    state = state.copyWith(prayerSoundMode: normalized);
  }

  Future<void> setCustomPrayerSound({
    required String? uri,
    required String? name,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (uri == null || uri.isEmpty) {
      await prefs.remove(_customPrayerSoundUriKey);
      await prefs.remove(_customPrayerSoundNameKey);
      await prefs.setString(_prayerSoundModeKey, 'adhan_classic');
      state = state.copyWith(
        clearCustomPrayerSound: true,
        prayerSoundMode: 'adhan_classic',
      );
    } else {
      await prefs.setString(_customPrayerSoundUriKey, uri);
      await prefs.setString(_customPrayerSoundNameKey, name ?? 'أذان مخصص');
      await prefs.setString(_prayerSoundModeKey, 'custom');
      state = state.copyWith(
        customPrayerSoundUri: uri,
        customPrayerSoundName: name ?? 'أذان مخصص',
        prayerSoundMode: 'custom',
      );
    }
  }

  Future<void> setPrayerAlertTimingMode(String mode) async {
    const allowed = {'actual', 'configured', 'both'};
    final normalized = allowed.contains(mode) ? mode : 'actual';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prayerAlertTimingKey, normalized);
    state = state.copyWith(prayerAlertTimingMode: normalized);
  }

  Future<void> setExtraWorshipReminders(List<WorshipReminder> list) async {
    final capped = list.take(15).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _extraWorshipKey,
      jsonEncode(capped.map((e) => e.toJson()).toList()),
    );
    state = state.copyWith(extraWorshipReminders: capped);
  }

  Future<void> toggleWorshipReminder(String id, bool enabled) async {
    final updated = state.extraWorshipReminders
        .map((w) => w.id == id ? w.copyWith(enabled: enabled) : w)
        .toList();
    await setExtraWorshipReminders(updated);
  }

  Future<void> upsertWorshipReminder(WorshipReminder reminder) async {
    final list = List<WorshipReminder>.from(state.extraWorshipReminders);
    final idx = list.indexWhere((w) => w.id == reminder.id);
    if (idx >= 0) {
      list[idx] = reminder;
    } else {
      list.add(reminder);
    }
    await setExtraWorshipReminders(list);
  }

  Future<void> removeWorshipReminder(String id) async {
    final updated =
        state.extraWorshipReminders.where((w) => w.id != id).toList();
    await setExtraWorshipReminders(updated);
  }

  Future<void> applySyncedSettings(Map<String, dynamic> map) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, PrayerConfig> nextConfigs = state.prayerConfigs;
    if (map['prayerConfigs'] is Map) {
      try {
        final raw = Map<String, dynamic>.from(map['prayerConfigs'] as Map);
        nextConfigs = raw.map(
          (k, v) => MapEntry(
            k,
            PrayerConfig.fromJson(Map<String, dynamic>.from(v as Map)),
          ),
        );
        await prefs.setString(
          _prayerConfigsKey,
          jsonEncode(nextConfigs.map((k, v) => MapEntry(k, v.toJson()))),
        );
      } catch (_) {}
    }

    final nextRamadan = map['isRamadanModeEnabled'] is bool
        ? map['isRamadanModeEnabled'] as bool
        : state.isRamadanModeEnabled;
    final nextTheme = map['themeMode'] is String
        ? map['themeMode'] as String
        : state.themeMode;
    final nextCalc = map['calculationMethod'] is String
        ? map['calculationMethod'] as String
        : state.calculationMethod;
    final nextConfirmDelete = map['confirmDeleteTasks'] is bool
        ? map['confirmDeleteTasks'] as bool
        : state.confirmDeleteTasks;
    final rawLang = map['languageCode'] ?? map['locale'];
    final nextLang = (rawLang is String && (rawLang == 'en' || rawLang == 'ar'))
        ? rawLang
        : state.languageCode;
    final nextWhatsNew = map['autoShowWhatsNew'] is bool
        ? map['autoShowWhatsNew'] as bool
        : state.autoShowWhatsNew;
    final rawProvider = map['activeAiProvider'];
    final nextProvider = (rawProvider is String && rawProvider.isNotEmpty)
        ? rawProvider
        : state.activeAiProvider;
    Map<String, String> nextModels = state.providerModels;
    if (map['providerModels'] is Map) {
      nextModels = {
        ...state.providerModels,
        ...Map<String, dynamic>.from(map['providerModels'] as Map)
            .map((k, v) => MapEntry(k, v.toString())),
      };
      await prefs.setString(_providerModelsKey, jsonEncode(nextModels));
    }
    await prefs.setString(_activeAiProviderKey, nextProvider);

    await prefs.setBool(_ramadanModeKey, nextRamadan);
    await prefs.setString(_themeModeKey, nextTheme);
    await prefs.setString(_calcMethodKey, nextCalc);
    await prefs.setBool(_confirmDeleteTasksKey, nextConfirmDelete);
    await prefs.setString(_languageCodeKey, nextLang);
    await prefs.setBool(_autoShowWhatsNewKey, nextWhatsNew);

    final hasManualRoutine = map.containsKey('manualActiveRoutineId');
    final rawManualRoutine = map['manualActiveRoutineId'];
    final String? nextManualRoutine = hasManualRoutine
        ? (rawManualRoutine is String && rawManualRoutine.isNotEmpty
            ? rawManualRoutine
            : null)
        : state.manualActiveRoutineId;
    if (hasManualRoutine) {
      if (nextManualRoutine == null) {
        await prefs.remove(_manualActiveRoutineKey);
      } else {
        await prefs.setString(_manualActiveRoutineKey, nextManualRoutine);
      }
    }

    final rawCalType = map['calendarType'];
    final nextCalType = (rawCalType is String &&
            (rawCalType == 'hijri' ||
                rawCalType == 'gregorian' ||
                rawCalType == 'both'))
        ? rawCalType
        : state.calendarType;
    final rawOffset = map['hijriOffsetDays'];
    final nextOffset = rawOffset is int
        ? rawOffset.clamp(-2, 2)
        : state.hijriOffsetDays;
    final nextAutoHijri = map['hijriAutoAdjust'] is bool
        ? map['hijriAutoAdjust'] as bool
        : state.hijriAutoAdjust;
    await prefs.setString(_calendarTypeKey, nextCalType);
    await prefs.setInt(_hijriOffsetKey, nextOffset);
    await prefs.setBool(_hijriAutoAdjustKey, nextAutoHijri);

    final nextNotifEnabled = map['notificationsEnabled'] is bool
        ? map['notificationsEnabled'] as bool
        : state.notificationsEnabled;
    final nextPrayerNotif = map['prayerNotificationsEnabled'] is bool
        ? map['prayerNotificationsEnabled'] as bool
        : state.prayerNotificationsEnabled;
    final nextTaskStartNotif = map['taskStartNotificationsEnabled'] is bool
        ? map['taskStartNotificationsEnabled'] as bool
        : state.taskStartNotificationsEnabled;
    final nextTaskEndConfirm = map['taskEndConfirmationEnabled'] is bool
        ? map['taskEndConfirmationEnabled'] as bool
        : state.taskEndConfirmationEnabled;
    final nextReminderMins = map['reminderMinutesBefore'] is int
        ? (map['reminderMinutesBefore'] as int).clamp(0, 60)
        : state.reminderMinutesBefore;
    List<int> nextReminderOffsets = state.reminderOffsetsMinutes;
    if (map['reminderOffsetsMinutes'] is List) {
      nextReminderOffsets = (map['reminderOffsetsMinutes'] as List)
          .map((e) => int.tryParse('$e') ?? 0)
          .where((m) => m >= 1 && m <= 120)
          .toSet()
          .take(10)
          .toList()
        ..sort();
    }
    final nextReducedEffects = map['reducedEffectsMode'] is bool
        ? map['reducedEffectsMode'] as bool
        : state.reducedEffectsMode;
    final nextRespectSleep = map['respectSleepQuietHours'] is bool
        ? map['respectSleepQuietHours'] as bool
        : state.respectSleepQuietHours;
    final rawSoundMode = map['notificationSoundMode'];
    final nextSoundMode = (rawSoundMode is String &&
            (rawSoundMode == 'default' ||
                rawSoundMode == 'silent' ||
                rawSoundMode == 'custom'))
        ? rawSoundMode
        : state.notificationSoundMode;

    final rawPrayerSound = map['prayerSoundMode'];
    final nextPrayerSound = (rawPrayerSound is String &&
            const {'adhan_classic', 'adhan_melodic', 'same', 'custom'}
                .contains(rawPrayerSound))
        ? rawPrayerSound
        : state.prayerSoundMode;

    final rawPrayerTiming = map['prayerAlertTimingMode'];
    final nextPrayerTiming = (rawPrayerTiming is String &&
            const {'actual', 'configured', 'both'}.contains(rawPrayerTiming))
        ? rawPrayerTiming
        : state.prayerAlertTimingMode;

    List<WorshipReminder> nextWorship = state.extraWorshipReminders;
    if (map['extraWorshipReminders'] is List) {
      final parsed = (map['extraWorshipReminders'] as List)
          .whereType<Map>()
          .map((e) => WorshipReminder.fromJson(Map<String, dynamic>.from(e)))
          .where((w) => w.id.isNotEmpty && w.title.isNotEmpty)
          .take(15)
          .toList();
      if (parsed.isNotEmpty) nextWorship = parsed;
    }

    await prefs.setBool(_notifEnabledKey, nextNotifEnabled);
    await prefs.setBool(_prayerNotifEnabledKey, nextPrayerNotif);
    await prefs.setBool(_taskStartNotifKey, nextTaskStartNotif);
    await prefs.setBool(_taskEndConfirmNotifKey, nextTaskEndConfirm);
    await prefs.setInt(_reminderMinutesKey, nextReminderMins);
    await prefs.setString(_reminderOffsetsKey, jsonEncode(nextReminderOffsets));
    await prefs.setBool(_respectSleepQuietKey, nextRespectSleep);
    await prefs.setString(_notifSoundModeKey, nextSoundMode);
    await prefs.setString(_prayerSoundModeKey, nextPrayerSound);
    await prefs.setString(_prayerAlertTimingKey, nextPrayerTiming);
    await prefs.setString(
      _extraWorshipKey,
      jsonEncode(nextWorship.map((e) => e.toJson()).toList()),
    );
    await prefs.setBool(_reducedEffectsKey, nextReducedEffects);

    state = state.copyWith(
      prayerConfigs: nextConfigs,
      isRamadanModeEnabled: nextRamadan,
      themeMode: nextTheme,
      calculationMethod: nextCalc,
      confirmDeleteTasks: nextConfirmDelete,
      languageCode: nextLang,
      autoShowWhatsNew: nextWhatsNew,
      activeAiProvider: nextProvider,
      providerModels: nextModels,
      manualActiveRoutineId: nextManualRoutine,
      clearManualActiveRoutineId: hasManualRoutine && nextManualRoutine == null,
      calendarType: nextCalType,
      hijriOffsetDays: nextOffset,
      hijriAutoAdjust: nextAutoHijri,
      notificationsEnabled: nextNotifEnabled,
      prayerNotificationsEnabled: nextPrayerNotif,
      taskStartNotificationsEnabled: nextTaskStartNotif,
      taskEndConfirmationEnabled: nextTaskEndConfirm,
      reminderMinutesBefore: nextReminderMins,
      reminderOffsetsMinutes: nextReminderOffsets,
      respectSleepQuietHours: nextRespectSleep,
      notificationSoundMode: nextSoundMode,
      prayerSoundMode: nextPrayerSound,
      prayerAlertTimingMode: nextPrayerTiming,
      extraWorshipReminders: nextWorship,
      reducedEffectsMode: nextReducedEffects,
    );
  }

  Future<void> resetSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_themeModeKey);
    await prefs.remove(_prayerConfigsKey);
    await prefs.remove(_geminiKey);
    await prefs.remove(_openaiKey);
    await prefs.remove(_apiKeysMapKey);
    await prefs.remove(_activeAiProviderKey);
    await prefs.remove(_providerModelsKey);
    await prefs.remove(_customEndpointsKey);
    await prefs.remove(_ramadanModeKey);
    await prefs.remove(_confirmDeleteTasksKey);
    await prefs.remove(_languageCodeKey);
    await prefs.remove(_autoShowWhatsNewKey);
    await prefs.remove(_manualActiveRoutineKey);
    await prefs.remove(_calendarTypeKey);
    await prefs.remove(_hijriOffsetKey);
    await prefs.remove(_hijriAutoAdjustKey);
    await prefs.remove(_notifEnabledKey);
    await prefs.remove(_prayerNotifEnabledKey);
    await prefs.remove(_taskStartNotifKey);
    await prefs.remove(_taskEndConfirmNotifKey);
    await prefs.remove(_reminderMinutesKey);
    await prefs.remove(_reminderOffsetsKey);
    await prefs.remove(_respectSleepQuietKey);
    await prefs.remove(_notifSoundModeKey);
    await prefs.remove(_prayerSoundModeKey);
    await prefs.remove(_prayerAlertTimingKey);
    await prefs.remove(_extraWorshipKey);
    await prefs.remove(_reducedEffectsKey);
    await prefs.remove(_customSoundUriKey);
    await prefs.remove(_customSoundNameKey);
    await prefs.remove(_customPrayerSoundUriKey);
    await prefs.remove(_customPrayerSoundNameKey);

    final defaultConfigs = {
      'Fajr': PrayerConfig(prayerName: 'Fajr', minutesOffsetFromAdhan: 0, durationMinutes: 20),
      'Dhuhr': PrayerConfig(prayerName: 'Dhuhr', minutesOffsetFromAdhan: 0, durationMinutes: 20),
      'Asr': PrayerConfig(prayerName: 'Asr', minutesOffsetFromAdhan: 0, durationMinutes: 20),
      'Maghrib': PrayerConfig(prayerName: 'Maghrib', minutesOffsetFromAdhan: 0, durationMinutes: 15),
      'Isha': PrayerConfig(prayerName: 'Isha', minutesOffsetFromAdhan: 0, durationMinutes: 25),
    };

    state = SiyaqSettings(
      geminiApiKey: '',
      openaiApiKey: '',
      apiKeys: const {},
      activeAiProvider: 'gemini',
      providerModels: const {},
      customEndpoints: const {},
      prayerConfigs: defaultConfigs,
      isRamadanModeEnabled: false,
      themeMode: 'system',
      confirmDeleteTasks: true,
      languageCode: 'ar',
      autoShowWhatsNew: true,
    );
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SiyaqSettings>(SettingsNotifier.new);
