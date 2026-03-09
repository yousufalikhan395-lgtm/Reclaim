import 'dart:math';
import 'package:reclaim/models/task_model.dart';

class TaskService {
  static List<TaskModel> getRandomTasks(List<TaskModel> allTasks, int count) {
    if (allTasks.length <= count) {
      return List.from(allTasks);
    }

    final random = Random();
    final shuffled = List<TaskModel>.from(allTasks)..shuffle(random);
    return shuffled.take(count).toList();
  }
}
