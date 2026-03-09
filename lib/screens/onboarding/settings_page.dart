import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/providers/settings_provider.dart';

class OnboardingSettingsPage extends StatefulWidget {
  final VoidCallback onComplete;
  final VoidCallback onBack;

  const OnboardingSettingsPage({
    super.key,
    required this.onComplete,
    required this.onBack,
  });

  @override
  State<OnboardingSettingsPage> createState() => _OnboardingSettingsPageState();
}

class _OnboardingSettingsPageState extends State<OnboardingSettingsPage> {
  late TextEditingController _snoozeController;
  late TextEditingController _taskTimerController;
  late TextEditingController _intentionalPauseController;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _snoozeController =
        TextEditingController(text: settings.snoozeDuration.toString());
    _taskTimerController =
        TextEditingController(text: settings.taskTimerDuration.toString());
    _intentionalPauseController = TextEditingController(
        text: settings.intentionalPauseDuration.toString());
  }

  @override
  void dispose() {
    _snoozeController.dispose();
    _taskTimerController.dispose();
    _intentionalPauseController.dispose();
    super.dispose();
  }

  int _parseValue(TextEditingController c, int min, int max, int fallback) {
    final text = c.text.trim();
    int? value = int.tryParse(text);
    if (value == null || value < min) return fallback;
    if (value > max) return max;
    return value;
  }

  Future<void> _save() async {
    final settings = context.read<SettingsProvider>();
    await settings
        .setSnoozeDuration(_parseValue(_snoozeController, 1, 120, 10));
    await settings
        .setTaskTimerDuration(_parseValue(_taskTimerController, 1, 120, 15));
    await settings.setIntentionalPauseDuration(
        _parseValue(_intentionalPauseController, 1, 300, 45));
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Text(
              'Settings',
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Set your preferred durations. You can change these anytime.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 40),
            _buildDurationInput(
              context,
              title: 'Snooze Duration',
              subtitle: 'Minutes to pause before showing interruption again',
              controller: _snoozeController,
              hint: '10',
            ),
            const SizedBox(height: 20),
            _buildDurationInput(
              context,
              title: 'Task Timer',
              subtitle: 'Minutes given to complete a task',
              controller: _taskTimerController,
              hint: '15',
            ),
            const SizedBox(height: 20),
            _buildDurationInput(
              context,
              title: 'Intentional Use Pause',
              subtitle: 'Minutes detection pauses for intentional usage',
              controller: _intentionalPauseController,
              hint: '45',
            ),
            const Spacer(),
            Row(
              children: [
                TextButton(
                  onPressed: widget.onBack,
                  child: const Text('Back'),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _save,
                  child: const Text('Get Started'),
                ),
              ],
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildDurationInput(
    BuildContext context, {
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required String hint,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: 14,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 12,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 100,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: TextStyle(
                      color: AppTheme.secondaryColor.withOpacity(0.4),
                      fontSize: 16,
                    ),
                    filled: true,
                    fillColor: AppTheme.backgroundDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppTheme.dividerColor,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppTheme.dividerColor,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppTheme.accentColor,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'minutes',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
