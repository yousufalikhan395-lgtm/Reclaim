import 'dart:convert';

class AppConfigModel {
  final String packageName;
  final String appName;
  final int usageThresholdMinutes; // per-app threshold
  final int gracePeriodSeconds; // per-app grace period after unlock
  final bool vibrationEnabled; // per-app vibration toggle

  AppConfigModel({
    required this.packageName,
    required this.appName,
    this.usageThresholdMinutes = 8,
    this.gracePeriodSeconds = 30,
    this.vibrationEnabled = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'packageName': packageName,
      'appName': appName,
      'usageThresholdMinutes': usageThresholdMinutes,
      'gracePeriodSeconds': gracePeriodSeconds,
      'vibrationEnabled': vibrationEnabled,
    };
  }

  factory AppConfigModel.fromJson(Map<String, dynamic> json) {
    return AppConfigModel(
      packageName: json['packageName'] as String,
      appName: json['appName'] as String,
      usageThresholdMinutes: json['usageThresholdMinutes'] as int? ?? 8,
      gracePeriodSeconds: json['gracePeriodSeconds'] as int? ?? 30,
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
    );
  }

  AppConfigModel copyWith({
    int? usageThresholdMinutes,
    int? gracePeriodSeconds,
    bool? vibrationEnabled,
  }) {
    return AppConfigModel(
      packageName: packageName,
      appName: appName,
      usageThresholdMinutes:
          usageThresholdMinutes ?? this.usageThresholdMinutes,
      gracePeriodSeconds: gracePeriodSeconds ?? this.gracePeriodSeconds,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    );
  }

  static String encodeMap(Map<String, AppConfigModel> configs) {
    final map = configs.map((k, v) => MapEntry(k, v.toJson()));
    return jsonEncode(map);
  }

  static Map<String, AppConfigModel> decodeMap(String jsonString) {
    final Map<String, dynamic> map = jsonDecode(jsonString);
    return map.map((k, v) =>
        MapEntry(k, AppConfigModel.fromJson(v as Map<String, dynamic>)));
  }
}
