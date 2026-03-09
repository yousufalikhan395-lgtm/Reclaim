import 'package:flutter/material.dart';
import 'package:reclaim/models/app_config_model.dart';
import 'package:reclaim/services/storage_service.dart';
import 'package:reclaim/constants/app_constants.dart';

class SettingsProvider extends ChangeNotifier {
  final StorageService _storage;
  Map<String, AppConfigModel> _appConfigs = {};

  SettingsProvider(this._storage) {
    _loadAppConfigs();
  }

  int get snoozeDuration => _storage.snoozeDuration;
  int get taskTimerDuration => _storage.taskTimerDuration;
  int get intentionalPauseDuration => _storage.intentionalPauseDuration;
  bool get globalVibrationEnabled => _storage.globalVibrationEnabled;
  List<String> get selectedApps => _storage.selectedApps;
  Map<String, String> get appNameMapping => _storage.appNameMapping;
  Map<String, AppConfigModel> get appConfigs => _appConfigs;

  void _loadAppConfigs() {
    final json = _storage.appConfigsJson;
    if (json != null && json.isNotEmpty) {
      _appConfigs = AppConfigModel.decodeMap(json);
    }
  }

  AppConfigModel getAppConfig(String packageName) {
    if (_appConfigs.containsKey(packageName)) {
      return _appConfigs[packageName]!;
    }
    // Return default config
    final name = appNameMapping[packageName] ?? packageName;
    return AppConfigModel(
      packageName: packageName,
      appName: name,
      usageThresholdMinutes: AppConstants.defaultUsageThresholdMinutes,
      gracePeriodSeconds: AppConstants.defaultGracePeriodSeconds,
      vibrationEnabled: AppConstants.defaultVibrationEnabled,
    );
  }

  Future<void> updateAppConfig(AppConfigModel config) async {
    _appConfigs[config.packageName] = config;
    await _storage.setAppConfigsJson(AppConfigModel.encodeMap(_appConfigs));
    notifyListeners();
  }

  Future<void> removeAppConfig(String packageName) async {
    _appConfigs.remove(packageName);
    await _storage.setAppConfigsJson(AppConfigModel.encodeMap(_appConfigs));
    notifyListeners();
  }

  Future<void> setSnoozeDuration(int minutes) async {
    await _storage.setSnoozeDuration(minutes);
    notifyListeners();
  }

  Future<void> setTaskTimerDuration(int minutes) async {
    await _storage.setTaskTimerDuration(minutes);
    notifyListeners();
  }

  Future<void> setIntentionalPauseDuration(int minutes) async {
    await _storage.setIntentionalPauseDuration(minutes);
    notifyListeners();
  }

  Future<void> setGlobalVibrationEnabled(bool value) async {
    await _storage.setGlobalVibrationEnabled(value);
    notifyListeners();
  }

  Future<void> updateSelectedApps(List<String> apps) async {
    await _storage.setSelectedApps(apps);
    // Clean up configs for removed apps
    _appConfigs.removeWhere((key, _) => !apps.contains(key));
    await _storage.setAppConfigsJson(AppConfigModel.encodeMap(_appConfigs));
    notifyListeners();
  }

  Future<void> updateAppNameMapping(Map<String, String> mapping) async {
    await _storage.setAppNameMapping(mapping);
    notifyListeners();
  }

  // Get all app configs as a list for native side
  List<Map<String, dynamic>> getAppConfigsForNative() {
    final apps = selectedApps;
    return apps.map((pkg) {
      final config = getAppConfig(pkg);
      return {
        'packageName': config.packageName,
        'usageThresholdMinutes': config.usageThresholdMinutes,
        'gracePeriodSeconds': config.gracePeriodSeconds,
        'vibrationEnabled': config.vibrationEnabled,
      };
    }).toList();
  }
}
