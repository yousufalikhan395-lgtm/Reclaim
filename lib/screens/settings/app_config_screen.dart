import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/models/app_config_model.dart';
import 'package:reclaim/providers/settings_provider.dart';

class AppConfigScreen extends StatefulWidget {
  final String packageName;

  const AppConfigScreen({super.key, required this.packageName});

  @override
  State<AppConfigScreen> createState() => _AppConfigScreenState();
}

class _AppConfigScreenState extends State<AppConfigScreen> {
  late TextEditingController _thresholdController;
  late TextEditingController _graceController;
  late bool _vibrationEnabled;
  late AppConfigModel _config;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _config = settings.getAppConfig(widget.packageName);
    _thresholdController =
        TextEditingController(text: _config.usageThresholdMinutes.toString());
    _graceController =
        TextEditingController(text: _config.gracePeriodSeconds.toString());
    _vibrationEnabled = _config.vibrationEnabled;
  }

  @override
  void dispose() {
    _thresholdController.dispose();
    _graceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    int threshold = int.tryParse(_thresholdController.text.trim()) ?? 8;
    int grace = int.tryParse(_graceController.text.trim()) ?? 30;

    if (threshold < 1) threshold = 1;
    if (threshold > 300) threshold = 300;
    if (grace < 0) grace = 0;
    if (grace > 300) grace = 300;

    final newConfig = _config.copyWith(
      usageThresholdMinutes: threshold,
      gracePeriodSeconds: grace,
      vibrationEnabled: _vibrationEnabled,
    );

    await context.read<SettingsProvider>().updateAppConfig(newConfig);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Settings saved for ${_config.appName}'),
          backgroundColor: AppTheme.cardDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_config.appName),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // App info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.accentSubtle,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.apps,
                        color: AppTheme.accentColor, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_config.appName,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontSize: 16)),
                        const SizedBox(height: 2),
                        Text(widget.packageName,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            _buildSectionTitle(context, 'DETECTION'),
            const SizedBox(height: 12),

            // Usage threshold
            _buildInputCard(
              context,
              title: 'Usage Threshold',
              subtitle:
                  'Minutes of continuous usage before triggering interruption',
              controller: _thresholdController,
              hint: '8',
              minVal: 1,
              maxVal: 300,
              unit: 'minutes',
            ),
            const SizedBox(height: 12),

            // Grace period
            _buildInputCard(
              context,
              title: 'Grace Period After Unlock',
              subtitle:
                  'Seconds to wait after phone unlock before monitoring this app. Allows quick legitimate checks.',
              controller: _graceController,
              hint: '30',
              minVal: 0,
              maxVal: 300,
              unit: 'seconds',
            ),
            const SizedBox(height: 24),

            _buildSectionTitle(context, 'FEEDBACK'),
            const SizedBox(height: 12),

            // Vibration toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SwitchListTile(
                title: Text('Vibrate on Interruption',
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(fontSize: 14)),
                subtitle: Text(
                    'A gentle vibration when the interruption screen appears',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontSize: 12)),
                value: _vibrationEnabled,
                onChanged: (v) {
                  setState(() => _vibrationEnabled = v);
                },
                activeColor: AppTheme.accentColor,
              ),
            ),
            const SizedBox(height: 32),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('Save Settings'),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
            color: AppTheme.secondaryColor,
          ),
    );
  }

  Widget _buildInputCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required String hint,
    required int minVal,
    required int maxVal,
    required String unit,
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
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontSize: 14)),
          const SizedBox(height: 4),
          Text(subtitle,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontSize: 12)),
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
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(fontSize: 18, fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: TextStyle(
                        color: AppTheme.secondaryColor.withOpacity(0.4),
                        fontSize: 16),
                    filled: true,
                    fillColor: AppTheme.backgroundDark,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: AppTheme.dividerColor)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: AppTheme.dividerColor)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: AppTheme.accentColor)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(unit,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 14)),
              const SizedBox(width: 8),
              Text('($minVal–$maxVal)',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 11,
                      color: AppTheme.secondaryColor.withOpacity(0.5))),
            ],
          ),
        ],
      ),
    );
  }
}
