class AppConstants {
  static const List<Map<String, String>> defaultDistractingApps = [
    {'name': 'Instagram', 'package': 'com.instagram.android'},
    {'name': 'YouTube', 'package': 'com.google.android.youtube'},
    {'name': 'Chrome', 'package': 'com.android.chrome'},
    {'name': 'Facebook', 'package': 'com.facebook.katana'},
    {'name': 'Twitter/X', 'package': 'com.twitter.android'},
    {'name': 'Reddit', 'package': 'com.reddit.frontpage'},
    {'name': 'Snapchat', 'package': 'com.snapchat.android'},
    {'name': 'TikTok', 'package': 'com.zhiliaoapp.musically'},
  ];

  // Detection thresholds (defaults, can be overridden per-app)
  static const int defaultUsageThresholdMinutes = 8;
  static const int microUnlockCount = 5;
  static const int microUnlockWindowMinutes = 15;
  static const int microSessionMaxSeconds = 90;

  // Default durations
  static const int defaultSnoozeDurationMinutes = 10;
  static const int defaultTaskTimerDurationMinutes = 15;
  static const int defaultIntentionalPauseDurationMinutes = 45;

  // Per-app defaults
  static const int defaultGracePeriodSeconds = 30;
  static const bool defaultVibrationEnabled = true;

  // Minimum tasks required
  static const int minimumTasksRequired = 3;

  // Reflection screen auto-dismiss duration
  static const int reflectionDismissSeconds = 4;

  // Number of random tasks to show on interruption
  static const int tasksToShowOnInterruption = 3;

  // Platform channel name
  static const String platformChannel = 'com.reclaim.app/monitor';

  // Daily summary notification hour
  static const int summaryNotificationHour = 21; // 9 PM
}
