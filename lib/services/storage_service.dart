import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Onboarding
  bool get isOnboardingComplete =>
      _prefs.getBool('onboarding_complete') ?? false;

  Future<void> setOnboardingComplete(bool value) =>
      _prefs.setBool('onboarding_complete', value);

  // Distracting apps
  List<String> get selectedApps => _prefs.getStringList('selected_apps') ?? [];

  Future<void> setSelectedApps(List<String> apps) =>
      _prefs.setStringList('selected_apps', apps);

  // App name mapping
  Future<void> setAppNameMapping(Map<String, String> mapping) async {
    final entries = mapping.entries.map((e) => '${e.key}::${e.value}').toList();
    await _prefs.setStringList('app_name_mapping', entries);
  }

  Map<String, String> get appNameMapping {
    final entries = _prefs.getStringList('app_name_mapping') ?? [];
    final map = <String, String>{};
    for (final entry in entries) {
      final parts = entry.split('::');
      if (parts.length == 2) {
        map[parts[0]] = parts[1];
      }
    }
    return map;
  }

  // App configs (per-app settings)
  String? get appConfigsJson => _prefs.getString('app_configs');

  Future<void> setAppConfigsJson(String json) =>
      _prefs.setString('app_configs', json);

  // Tasks
  String? get tasksJson => _prefs.getString('tasks');

  Future<void> setTasksJson(String json) => _prefs.setString('tasks', json);

  // Settings
  int get snoozeDuration => _prefs.getInt('snooze_duration') ?? 10;

  Future<void> setSnoozeDuration(int minutes) =>
      _prefs.setInt('snooze_duration', minutes);

  int get taskTimerDuration => _prefs.getInt('task_timer_duration') ?? 15;

  Future<void> setTaskTimerDuration(int minutes) =>
      _prefs.setInt('task_timer_duration', minutes);

  int get intentionalPauseDuration =>
      _prefs.getInt('intentional_pause_duration') ?? 45;

  Future<void> setIntentionalPauseDuration(int minutes) =>
      _prefs.setInt('intentional_pause_duration', minutes);

  // Global vibration default
  bool get globalVibrationEnabled =>
      _prefs.getBool('global_vibration_enabled') ?? true;

  Future<void> setGlobalVibrationEnabled(bool value) =>
      _prefs.setBool('global_vibration_enabled', value);

  // Service running state
  bool get isServiceRunning => _prefs.getBool('service_running') ?? false;

  Future<void> setServiceRunning(bool value) =>
      _prefs.setBool('service_running', value);

  // Daily summaries
  String? get summariesJson => _prefs.getString('daily_summaries');

  Future<void> setSummariesJson(String json) =>
      _prefs.setString('daily_summaries', json);
}
