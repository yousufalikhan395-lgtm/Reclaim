import 'dart:convert';
import 'package:uuid/uuid.dart';

class TaskModel {
  final String id;
  final String title;
  final DateTime createdAt;

  TaskModel({
    String? id,
    required this.title,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] as String,
      title: json['title'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  static String encodeList(List<TaskModel> tasks) {
    return jsonEncode(tasks.map((t) => t.toJson()).toList());
  }

  static List<TaskModel> decodeList(String jsonString) {
    final List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((j) => TaskModel.fromJson(j)).toList();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
