import 'package:flutter/services.dart';
import 'package:reclaim/constants/app_constants.dart';

class PlatformChannelService {
  static const MethodChannel _channel =
      MethodChannel(AppConstants.platformChannel);

  static Future<String?> getInitialRoute() async {
    try {
      final result = await _channel.invokeMethod<String>('getInitialRoute');
      return result;
    } catch (e) {
      return null;
    }
  }

  static Future<bool> hasUsageStatsPermission() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('hasUsageStatsPermission');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<void> requestUsageStatsPermission() async {
    try {
      await _channel.invokeMethod('requestUsageStatsPermission');
    } catch (e) {}
  }

  static Future<bool> hasOverlayPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasOverlayPermission');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<void> requestOverlayPermission() async {
    try {
      await _channel.invokeMethod('requestOverlayPermission');
    } catch (e) {}
  }

  static Future<bool> hasNotificationPermission() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('hasNotificationPermission');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<void> requestNotificationPermission() async {
    try {
      await _channel.invokeMethod('requestNotificationPermission');
    } catch (e) {}
  }

  static Future<void> requestBatteryOptimizationExemption() async {
    try {
      await _channel.invokeMethod('requestBatteryOptimizationExemption');
    } catch (e) {}
  }

  static Future<bool> isBatteryOptimizationExempt() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('isBatteryOptimizationExempt');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  // Service control — now with per-app configs
  static Future<void> startMonitorService({
    required List<String> appPackages,
    required List<Map<String, dynamic>> appConfigs,
    required int snoozeDurationMinutes,
    required int taskTimerDurationMinutes,
    required int intentionalPauseDurationMinutes,
    required bool globalVibrationEnabled,
  }) async {
    try {
      await _channel.invokeMethod('startMonitorService', {
        'appPackages': appPackages,
        'appConfigs': appConfigs,
        'snoozeDurationMinutes': snoozeDurationMinutes,
        'taskTimerDurationMinutes': taskTimerDurationMinutes,
        'intentionalPauseDurationMinutes': intentionalPauseDurationMinutes,
        'globalVibrationEnabled': globalVibrationEnabled,
      });
    } catch (e) {}
  }

  static Future<void> stopMonitorService() async {
    try {
      await _channel.invokeMethod('stopMonitorService');
    } catch (e) {}
  }

  static Future<bool> isServiceRunning() async {
    try {
      final result = await _channel.invokeMethod<bool>('isServiceRunning');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<void> pauseForApp({
    required String packageName,
    required int durationMinutes,
  }) async {
    try {
      await _channel.invokeMethod('pauseForApp', {
        'packageName': packageName,
        'durationMinutes': durationMinutes,
      });
    } catch (e) {}
  }

  static Future<void> snooze({required int durationMinutes}) async {
    try {
      await _channel.invokeMethod('snooze', {
        'durationMinutes': durationMinutes,
      });
    } catch (e) {}
  }

  static Future<void> startTaskTimer({required int durationMinutes}) async {
    try {
      await _channel.invokeMethod('startTaskTimer', {
        'durationMinutes': durationMinutes,
      });
    } catch (e) {}
  }

  static Future<void> resetAllTimers() async {
    try {
      await _channel.invokeMethod('resetAllTimers');
    } catch (e) {}
  }

  static Future<List<Map<String, String>>> getInstalledApps() async {
    try {
      final result = await _channel.invokeMethod('getInstalledApps');
      if (result != null) {
        final List<dynamic> apps = result;
        return apps.map((app) {
          final Map<dynamic, dynamic> appMap = app;
          return {
            'name': appMap['name']?.toString() ?? '',
            'package': appMap['package']?.toString() ?? '',
          };
        }).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<void> closeOverlay() async {
    try {
      await _channel.invokeMethod('closeOverlay');
    } catch (e) {}
  }

  // Get timer states from native
  static Future<Map<String, dynamic>> getTimerStates() async {
    try {
      final result = await _channel.invokeMethod('getTimerStates');
      if (result != null) {
        return Map<String, dynamic>.from(result);
      }
      return {};
    } catch (e) {
      return {};
    }
  }

  // Trigger test interruption
  static Future<void> triggerTestInterruption() async {
    try {
      await _channel.invokeMethod('triggerTestInterruption');
    } catch (e) {}
  }
}
