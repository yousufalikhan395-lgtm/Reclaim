import 'dart:convert';

class DailySummaryModel {
  final String date; // yyyy-MM-dd
  int totalInterruptions;
  int tasksChosen;
  int tasksCompleted;
  int tasksSkipped;
  int snoozeCount;
  int intentionalUseCount;

  DailySummaryModel({
    required this.date,
    this.totalInterruptions = 0,
    this.tasksChosen = 0,
    this.tasksCompleted = 0,
    this.tasksSkipped = 0,
    this.snoozeCount = 0,
    this.intentionalUseCount = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'totalInterruptions': totalInterruptions,
      'tasksChosen': tasksChosen,
      'tasksCompleted': tasksCompleted,
      'tasksSkipped': tasksSkipped,
      'snoozeCount': snoozeCount,
      'intentionalUseCount': intentionalUseCount,
    };
  }

  factory DailySummaryModel.fromJson(Map<String, dynamic> json) {
    return DailySummaryModel(
      date: json['date'] as String,
      totalInterruptions: json['totalInterruptions'] as int? ?? 0,
      tasksChosen: json['tasksChosen'] as int? ?? 0,
      tasksCompleted: json['tasksCompleted'] as int? ?? 0,
      tasksSkipped: json['tasksSkipped'] as int? ?? 0,
      snoozeCount: json['snoozeCount'] as int? ?? 0,
      intentionalUseCount: json['intentionalUseCount'] as int? ?? 0,
    );
  }

  static String encodeMap(Map<String, DailySummaryModel> summaries) {
    final map = summaries.map((k, v) => MapEntry(k, v.toJson()));
    return jsonEncode(map);
  }

  static Map<String, DailySummaryModel> decodeMap(String jsonString) {
    final Map<String, dynamic> map = jsonDecode(jsonString);
    return map.map((k, v) =>
        MapEntry(k, DailySummaryModel.fromJson(v as Map<String, dynamic>)));
  }
}
