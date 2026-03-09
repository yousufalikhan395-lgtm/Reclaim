import 'package:flutter/material.dart';
import 'package:reclaim/models/task_model.dart';
import 'package:reclaim/services/storage_service.dart';
import 'package:reclaim/constants/app_constants.dart';
import 'package:reclaim/services/task_service.dart';

class TaskProvider extends ChangeNotifier {
  final StorageService _storage;
  List<TaskModel> _tasks = [];

  TaskProvider(this._storage) {
    _loadTasks();
  }

  List<TaskModel> get tasks => _tasks;
  bool get hasMinimumTasks =>
      _tasks.length >= AppConstants.minimumTasksRequired;
  int get taskCount => _tasks.length;

  void _loadTasks() {
    final json = _storage.tasksJson;
    if (json != null && json.isNotEmpty) {
      _tasks = TaskModel.decodeList(json);
    }
    notifyListeners();
  }

  Future<void> addTask(String title) async {
    final task = TaskModel(title: title.trim());
    _tasks.add(task);
    await _saveTasks();
    notifyListeners();
  }

  Future<void> removeTask(String id) async {
    _tasks.removeWhere((t) => t.id == id);
    await _saveTasks();
    notifyListeners();
  }

  Future<void> editTask(String id, String newTitle) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      _tasks[index] = TaskModel(
        id: _tasks[index].id,
        title: newTitle.trim(),
        createdAt: _tasks[index].createdAt,
      );
      await _saveTasks();
      notifyListeners();
    }
  }

  List<TaskModel> getRandomTasks() {
    return TaskService.getRandomTasks(
      _tasks,
      AppConstants.tasksToShowOnInterruption,
    );
  }

  Future<void> _saveTasks() async {
    await _storage.setTasksJson(TaskModel.encodeList(_tasks));
  }
}
