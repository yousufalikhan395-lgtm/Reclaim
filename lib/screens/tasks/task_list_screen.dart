import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/constants/app_constants.dart';
import 'package:reclaim/constants/task_suggestions.dart';
import 'package:reclaim/providers/task_provider.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _showSuggestions = false;

  void _addTask(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    context.read<TaskProvider>().addTask(trimmed);
    _controller.clear();
    FocusScope.of(context).unfocus();
  }

  void _editTask(String id, String currentTitle) {
    final editController = TextEditingController(text: currentTitle);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: Text('Edit Task',
            style: Theme.of(context).textTheme.headlineMedium),
        content: TextField(
          controller: editController,
          autofocus: true,
          style: Theme.of(context).textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: 'Task name',
            hintStyle: TextStyle(color: AppTheme.secondaryColor),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.dividerColor)),
            focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.accentColor)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final newTitle = editController.text.trim();
              if (newTitle.isNotEmpty) {
                context.read<TaskProvider>().editTask(id, newTitle);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _deleteTask(String id, String title) {
    context.read<TaskProvider>().removeTask(id);

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted "$title"'),
        backgroundColor: AppTheme.cardDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppTheme.accentColor,
          onPressed: () {
            context.read<TaskProvider>().addTask(title);
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Tasks'),
        actions: [
          TextButton.icon(
            onPressed: () {
              setState(() => _showSuggestions = !_showSuggestions);
            },
            icon: Icon(
              _showSuggestions ? Icons.close : Icons.lightbulb_outline,
              size: 18,
              color: AppTheme.accentColor,
            ),
            label: Text(
              _showSuggestions ? 'Hide' : 'Ideas',
              style: const TextStyle(color: AppTheme.accentColor, fontSize: 13),
            ),
          ),
        ],
      ),
      body: Consumer<TaskProvider>(
        builder: (context, taskProvider, _) {
          return Column(
            children: [
              // Info bar
              if (!taskProvider.hasMinimumTasks)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.accentSubtle,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Add at least ${AppConstants.minimumTasksRequired} tasks. These are things you\'d rather be doing.',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontSize: 12, color: AppTheme.accentColor),
                  ),
                ),

              // Suggestions panel
              if (_showSuggestions) _buildSuggestionsPanel(taskProvider),

              // Task list
              Expanded(
                child: taskProvider.tasks.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.task_alt_outlined,
                                size: 48,
                                color:
                                    AppTheme.secondaryColor.withOpacity(0.5)),
                            const SizedBox(height: 16),
                            Text('No tasks yet',
                                style: Theme.of(context).textTheme.bodyMedium),
                            const SizedBox(height: 8),
                            Text(
                              'Add things you\'d rather be doing\nwhen you drift.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontSize: 12),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _showSuggestions = true),
                              icon:
                                  const Icon(Icons.lightbulb_outline, size: 18),
                              label: const Text('See suggestions'),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        itemCount: taskProvider.tasks.length,
                        itemBuilder: (context, index) {
                          final task = taskProvider.tasks[index];
                          return Dismissible(
                            key: Key(task.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 16),
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.errorColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.delete_outline,
                                  color: AppTheme.errorColor),
                            ),
                            onDismissed: (_) =>
                                _deleteTask(task.id, task.title),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.cardDark,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                title: Text(task.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(fontSize: 14)),
                                trailing: IconButton(
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 18, color: AppTheme.secondaryColor),
                                  onPressed: () =>
                                      _editTask(task.id, task.title),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // Add task input
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceDark,
                  border: Border(top: BorderSide(color: AppTheme.dividerColor)),
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          style: Theme.of(context).textTheme.bodyLarge,
                          decoration: InputDecoration(
                            hintText: 'e.g., Read 5 pages',
                            hintStyle:
                                TextStyle(color: AppTheme.secondaryColor),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppTheme.dividerColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: AppTheme.dividerColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppTheme.accentColor),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            filled: true,
                            fillColor: AppTheme.cardDark,
                          ),
                          onSubmitted: (v) => _addTask(v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => _addTask(_controller.text),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.accentColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.add,
                              color: AppTheme.backgroundDark),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSuggestionsPanel(TaskProvider taskProvider) {
    // Filter out suggestions that are already added
    final existingTitles =
        taskProvider.tasks.map((t) => t.title.toLowerCase()).toSet();
    final available = TaskSuggestions.suggestions
        .where((s) => !existingTitles.contains(s.toLowerCase()))
        .toList();

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 200),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.accentColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Quick Add',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                  color: AppTheme.accentColor)),
          const SizedBox(height: 8),
          Flexible(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: available.map((suggestion) {
                  return GestureDetector(
                    onTap: () {
                      taskProvider.addTask(suggestion);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundDark,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.dividerColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add,
                              size: 14, color: AppTheme.accentColor),
                          const SizedBox(width: 6),
                          Text(suggestion,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontSize: 12)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
