import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_constants.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/providers/task_provider.dart';
import 'package:reclaim/providers/settings_provider.dart';
import 'package:reclaim/providers/service_provider.dart';
import 'package:reclaim/services/summary_service.dart';
import 'package:reclaim/screens/tasks/task_list_screen.dart';
import 'package:reclaim/screens/settings/settings_screen.dart';
import 'package:reclaim/screens/summary/daily_summary_screen.dart';
import 'package:reclaim/services/platform_channel_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Map<String, dynamic> _timerStates = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkServiceStatus();
    _pollTimerStates();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkServiceStatus();
      _pollTimerStates();
    }
  }

  Future<void> _checkServiceStatus() async {
    await context.read<MonitorServiceProvider>().checkStatus();
  }

  Future<void> _pollTimerStates() async {
    final states = await PlatformChannelService.getTimerStates();
    if (mounted) {
      setState(() => _timerStates = states);
    }
  }

  Future<void> _toggleService() async {
    final serviceProvider = context.read<MonitorServiceProvider>();
    final taskProvider = context.read<TaskProvider>();
    final settings = context.read<SettingsProvider>();

    if (serviceProvider.isRunning) {
      await serviceProvider.stopService();
    } else {
      if (!taskProvider.hasMinimumTasks) {
        _showMinimumTasksDialog();
        return;
      }
      if (settings.selectedApps.isEmpty) {
        _showNoAppsDialog();
        return;
      }

      await serviceProvider.startService(
        appPackages: settings.selectedApps,
        appConfigs: settings.getAppConfigsForNative(),
        snoozeDurationMinutes: settings.snoozeDuration,
        taskTimerDurationMinutes: settings.taskTimerDuration,
        intentionalPauseDurationMinutes: settings.intentionalPauseDuration,
        globalVibrationEnabled: settings.globalVibrationEnabled,
      );
    }
    _pollTimerStates();
  }

  void _showMinimumTasksDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: Text('Not enough tasks',
            style: Theme.of(context).textTheme.headlineMedium),
        content: Text(
            'You need at least ${AppConstants.minimumTasksRequired} tasks before starting.',
            style: Theme.of(context).textTheme.bodyMedium),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const TaskListScreen()));
            },
            child: const Text('Add Tasks'),
          ),
        ],
      ),
    );
  }

  void _showNoAppsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: Text('No apps selected',
            style: Theme.of(context).textTheme.headlineMedium),
        content: Text('Select at least one distracting app to monitor.',
            style: Theme.of(context).textTheme.bodyMedium),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
            child: const Text('Settings'),
          ),
        ],
      ),
    );
  }

  String _formatRemaining(int remainingMs) {
    if (remainingMs <= 0) return '';
    final minutes = (remainingMs / 60000).ceil();
    if (minutes >= 60) {
      final h = minutes ~/ 60;
      final m = minutes % 60;
      return '${h}h ${m}m remaining';
    }
    return '${minutes}m remaining';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Reclaim',
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          color: AppTheme.accentColor,
                          letterSpacing: 2,
                        ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.bar_chart_rounded,
                            color: AppTheme.secondaryColor, size: 22),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const DailySummaryScreen()),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.settings_outlined,
                            color: AppTheme.secondaryColor),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const SettingsScreen()),
                          ).then((_) => _pollTimerStates());
                        },
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Status card
              Consumer<MonitorServiceProvider>(
                builder: (context, service, _) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: service.isRunning
                            ? AppTheme.accentColor.withOpacity(0.2)
                            : AppTheme.dividerColor,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          service.isRunning
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 48,
                          color: service.isRunning
                              ? AppTheme.accentColor
                              : AppTheme.secondaryColor,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          service.isRunning
                              ? 'Watching for drift'
                              : 'Not active',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                color: service.isRunning
                                    ? AppTheme.primaryColor
                                    : AppTheme.secondaryColor,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          service.isRunning
                              ? 'Reclaim is monitoring your selected apps.'
                              : 'Tap below to start monitoring.',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: service.isRunning
                              ? OutlinedButton(
                                  onPressed: _toggleService,
                                  child: const Text('Stop'),
                                )
                              : ElevatedButton(
                                  onPressed: _toggleService,
                                  child: const Text('Start Monitoring'),
                                ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Active timers
              Consumer<MonitorServiceProvider>(
                builder: (context, service, _) {
                  if (!service.isRunning) return const SizedBox.shrink();
                  return _buildTimerStates();
                },
              ),
              const SizedBox(height: 16),

              // Today's summary mini card
              _buildTodaySummaryCard(),
              const SizedBox(height: 16),

              // Tasks card
              Consumer<TaskProvider>(
                builder: (context, tasks, _) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const TaskListScreen()),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Your Tasks',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(fontSize: 14)),
                                const SizedBox(height: 4),
                                Text(
                                    '${tasks.taskCount} task${tasks.taskCount == 1 ? '' : 's'}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontSize: 12)),
                                if (!tasks.hasMinimumTasks)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                        'Need at least ${AppConstants.minimumTasksRequired}',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.accentColor)),
                                  ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right,
                              color: AppTheme.secondaryColor),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const Spacer(),
              Center(
                child: Text(
                  'A digital mirror that appears when you drift.',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 12, fontStyle: FontStyle.italic),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimerStates() {
    final isSnoozed = _timerStates['isSnoozed'] == true;
    final snoozeRemaining = _timerStates['snoozeRemainingMs'] as int? ?? 0;
    final isTaskTimer = _timerStates['isTaskTimerRunning'] == true;
    final taskRemaining = _timerStates['taskTimerRemainingMs'] as int? ?? 0;
    final isIntentional = _timerStates['isPausedIntentional'] == true;
    final intentionalRemaining =
        _timerStates['intentionalPauseRemainingMs'] as int? ?? 0;

    final active = <Widget>[];

    if (isSnoozed && snoozeRemaining > 0) {
      active.add(_buildTimerChip(
        Icons.snooze,
        'Snoozed',
        _formatRemaining(snoozeRemaining),
        AppTheme.secondaryColor,
      ));
    }
    if (isTaskTimer && taskRemaining > 0) {
      active.add(_buildTimerChip(
        Icons.timer_outlined,
        'Task timer',
        _formatRemaining(taskRemaining),
        AppTheme.accentColor,
      ));
    }
    if (isIntentional && intentionalRemaining > 0) {
      active.add(_buildTimerChip(
        Icons.pause_circle_outline,
        'Intentional pause',
        _formatRemaining(intentionalRemaining),
        AppTheme.secondaryColor,
      ));
    }

    if (active.isEmpty) return const SizedBox.shrink();

    return Column(children: active);
  }

  Widget _buildTimerChip(
      IconData icon, String label, String remaining, Color color) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontSize: 13, color: color)),
          const Spacer(),
          Text(remaining,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildTodaySummaryCard() {
    final summaryService = context.read<SummaryService>();
    final today = summaryService.getToday();

    if (today.totalInterruptions == 0) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DailySummaryScreen()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Today',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontSize: 12)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _buildMiniStat(
                        '${today.totalInterruptions}', 'interruptions'),
                    const SizedBox(width: 16),
                    _buildMiniStat('${today.tasksCompleted}', 'tasks done'),
                  ],
                ),
              ],
            ),
            const Spacer(),
            const Icon(Icons.chevron_right,
                color: AppTheme.secondaryColor, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStat(String value, String label) {
    return Row(
      children: [
        Text(value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: AppTheme.accentColor)),
        const SizedBox(width: 4),
        Text(label,
            style:
                Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11)),
      ],
    );
  }
}
