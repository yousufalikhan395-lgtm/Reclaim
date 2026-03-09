import 'package:flutter/material.dart';
import 'package:reclaim/services/platform_channel_service.dart';

class MonitorServiceProvider extends ChangeNotifier {
  bool _isRunning = false;

  bool get isRunning => _isRunning;

  Future<void> checkStatus() async {
    _isRunning = await PlatformChannelService.isServiceRunning();
    notifyListeners();
  }

  Future<void> startService({
    required List<String> appPackages,
    required List<Map<String, dynamic>> appConfigs,
    required int snoozeDurationMinutes,
    required int taskTimerDurationMinutes,
    required int intentionalPauseDurationMinutes,
    required bool globalVibrationEnabled,
  }) async {
    await PlatformChannelService.startMonitorService(
      appPackages: appPackages,
      appConfigs: appConfigs,
      snoozeDurationMinutes: snoozeDurationMinutes,
      taskTimerDurationMinutes: taskTimerDurationMinutes,
      intentionalPauseDurationMinutes: intentionalPauseDurationMinutes,
      globalVibrationEnabled: globalVibrationEnabled,
    );
    _isRunning = true;
    notifyListeners();
  }

  Future<void> stopService() async {
    await PlatformChannelService.stopMonitorService();
    _isRunning = false;
    notifyListeners();
  }
}
