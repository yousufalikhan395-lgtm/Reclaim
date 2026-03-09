import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/models/task_model.dart';
import 'package:reclaim/providers/task_provider.dart';
import 'package:reclaim/providers/settings_provider.dart';
import 'package:reclaim/services/platform_channel_service.dart';
import 'package:reclaim/services/summary_service.dart';

class InterruptionScreen extends StatefulWidget {
  const InterruptionScreen({super.key});

  @override
  State<InterruptionScreen> createState() => _InterruptionScreenState();
}

class _InterruptionScreenState extends State<InterruptionScreen>
    with TickerProviderStateMixin {
  List<TaskModel> _allTasks = [];
  List<TaskModel> _displayedTasks = [];
  bool _initialized = false;
  bool _isSpinning = false;
  bool _spinComplete = false;
  TaskModel? _spinResult;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  int _currentSpinIndex = 0;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
        duration: const Duration(milliseconds: 800), vsync: this);
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final taskProvider = context.read<TaskProvider>();
      _allTasks = List.from(taskProvider.tasks);
      _displayedTasks = taskProvider.getRandomTasks();
      _fadeController.forward();

      // Record interruption
      context.read<SummaryService>().recordInterruption();

      // Vibration
      final settings = context.read<SettingsProvider>();
      if (settings.globalVibrationEnabled) {
        HapticFeedback.mediumImpact();
      }
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _startSpin() {
    if (_isSpinning || _allTasks.isEmpty) return;
    setState(() {
      _isSpinning = true;
      _spinComplete = false;
      _spinResult = null;
    });
    final random = Random();
    final resultIndex = random.nextInt(_allTasks.length);
    final totalSteps = _allTasks.length * 4 + resultIndex + 1;
    _animateSpinStep(0, totalSteps, resultIndex);
  }

  void _animateSpinStep(int step, int totalSteps, int resultIndex) {
    if (step >= totalSteps) {
      setState(() {
        _isSpinning = false;
        _spinComplete = true;
        _spinResult = _allTasks[resultIndex];
        _currentSpinIndex = resultIndex;
      });
      HapticFeedback.heavyImpact();
      return;
    }
    final progress = step / totalSteps;
    int delayMs;
    if (progress < 0.5) {
      delayMs = 60;
    } else if (progress < 0.75) {
      delayMs = 100;
    } else if (progress < 0.9) {
      delayMs = 180;
    } else {
      delayMs = 300;
    }
    setState(() => _currentSpinIndex = step % _allTasks.length);

    // Light tick during spin
    if (step % 3 == 0) HapticFeedback.selectionClick();

    Future.delayed(Duration(milliseconds: delayMs), () {
      if (mounted) _animateSpinStep(step + 1, totalSteps, resultIndex);
    });
  }

  void _onTaskSelected(TaskModel task) {
    final settings = context.read<SettingsProvider>();
    context.read<SummaryService>().recordTaskChosen();
    PlatformChannelService.startTaskTimer(
        durationMinutes: settings.taskTimerDuration);
    _closeAndPop();
  }

  void _onSnooze() {
    final settings = context.read<SettingsProvider>();
    context.read<SummaryService>().recordSnooze();
    PlatformChannelService.snooze(durationMinutes: settings.snoozeDuration);
    _closeAndPop();
  }

  void _onIntentionalUse() {
    final settings = context.read<SettingsProvider>();
    context.read<SummaryService>().recordIntentionalUse();
    PlatformChannelService.pauseForApp(
        packageName: '', durationMinutes: settings.intentionalPauseDuration);
    _closeAndPop();
  }

  void _closeAndPop() {
    PlatformChannelService.closeOverlay();
    if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  void _resetSpin() {
    setState(() {
      _spinComplete = false;
      _spinResult = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: _isSpinning
                  ? _buildSpinningView()
                  : _spinComplete
                      ? _buildSpinResultView()
                      : _buildNormalView(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNormalView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),
        Text('You\'ve been\nhere for a while.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .displayLarge
                ?.copyWith(fontSize: 28, height: 1.3)),
        const SizedBox(height: 48),
        if (_displayedTasks.isEmpty)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                  'No tasks available.\nAdd tasks in the app to see them here.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium))
        else
          ..._displayedTasks.map((task) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _onTaskSelected(task),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.cardDark,
                      foregroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 18),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppTheme.dividerColor)),
                      elevation: 0,
                    ),
                    child: Text(task.title,
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(fontSize: 16)),
                  ),
                ),
              )),
        const SizedBox(height: 8),
        if (_allTasks.length > 1)
          GestureDetector(
            onTap: _startSpin,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                  border:
                      Border.all(color: AppTheme.accentColor.withOpacity(0.4)),
                  borderRadius: BorderRadius.circular(24)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.casino_outlined,
                      size: 20, color: AppTheme.accentColor),
                  const SizedBox(width: 8),
                  Text('Spin Instead',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          color: AppTheme.accentColor,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        const Spacer(flex: 1),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _onSnooze,
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: AppTheme.dividerColor)),
            child: Consumer<SettingsProvider>(
              builder: (context, settings, _) => Text(
                  'Snooze ${settings.snoozeDuration}m',
                  style: const TextStyle(fontSize: 15)),
            ),
          ),
        ),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: _onIntentionalUse,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('I\'m using this intentionally',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                    decoration: TextDecoration.underline,
                    decorationColor: AppTheme.secondaryColor)),
          ),
        ),
        const SizedBox(height: 48),
      ],
    );
  }

  Widget _buildSpinningView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),
        Text('Spinning...',
            style: Theme.of(context)
                .textTheme
                .displayMedium
                ?.copyWith(color: AppTheme.accentColor, letterSpacing: 2)),
        const SizedBox(height: 48),
        SizedBox(height: 300, child: _buildSpinWheel()),
        const Spacer(flex: 2),
      ],
    );
  }

  Widget _buildSpinWheel() {
    if (_allTasks.isEmpty) return const SizedBox.shrink();
    return Stack(
      alignment: Alignment.center,
      children: [
        Center(
          child: Container(
            height: 64,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.accentColor, width: 2),
                color: AppTheme.accentColor.withOpacity(0.08)),
          ),
        ),
        Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: _buildVisibleItems()),
      ],
    );
  }

  List<Widget> _buildVisibleItems() {
    if (_allTasks.isEmpty) return [];
    final items = <Widget>[];
    for (int offset = -2; offset <= 2; offset++) {
      int index = (_currentSpinIndex + offset) % _allTasks.length;
      if (index < 0) index += _allTasks.length;
      final task = _allTasks[index];
      final isCurrent = offset == 0;
      final dist = offset.abs();
      double opacity = isCurrent ? 1.0 : (dist == 1 ? 0.4 : 0.15);
      double scale = isCurrent ? 1.0 : (dist == 1 ? 0.85 : 0.7);
      items.add(AnimatedOpacity(
        duration: const Duration(milliseconds: 50),
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
                color: isCurrent ? AppTheme.cardDark : Colors.transparent,
                borderRadius: BorderRadius.circular(12)),
            child: Text(task.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: isCurrent ? 18 : 14,
                    fontWeight: isCurrent ? FontWeight.w500 : FontWeight.w300,
                    color: isCurrent
                        ? AppTheme.primaryColor
                        : AppTheme.secondaryColor)),
          ),
        ),
      ));
    }
    return items;
  }

  Widget _buildSpinResultView() {
    final task = _spinResult;
    if (task == null) return _buildNormalView();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),
        Icon(Icons.casino,
            size: 36, color: AppTheme.accentColor.withOpacity(0.6)),
        const SizedBox(height: 16),
        Text('The wheel chose:',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontSize: 14, letterSpacing: 0.5)),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: AppTheme.accentColor.withOpacity(0.3), width: 1.5)),
          child: Text(task.title,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .displayMedium
                  ?.copyWith(fontSize: 22, fontWeight: FontWeight.w400)),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _onTaskSelected(task),
            style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18)),
            child: const Text('Accept & Start', style: TextStyle(fontSize: 16)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              _resetSpin();
              _startSpin();
            },
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: AppTheme.dividerColor)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.refresh, size: 18, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                const Text('Spin Again', style: TextStyle(fontSize: 15)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
            onPressed: _resetSpin,
            child: Text('Back to task list',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontSize: 13))),
        const Spacer(flex: 2),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _onSnooze,
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: AppTheme.dividerColor)),
            child: Consumer<SettingsProvider>(
              builder: (context, settings, _) => Text(
                  'Snooze ${settings.snoozeDuration}m',
                  style: const TextStyle(fontSize: 15)),
            ),
          ),
        ),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: _onIntentionalUse,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('I\'m using this intentionally',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 12,
                    decoration: TextDecoration.underline,
                    decorationColor: AppTheme.secondaryColor)),
          ),
        ),
        const SizedBox(height: 48),
      ],
    );
  }
}
