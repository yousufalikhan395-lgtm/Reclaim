import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/providers/settings_provider.dart';
import 'package:reclaim/providers/service_provider.dart';
import 'package:reclaim/screens/settings/app_config_screen.dart';
import 'package:reclaim/services/platform_channel_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loadingApps = false;
  List<Map<String, String>> _installedApps = [];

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

  Future<void> _showAddAppDialog() async {
    if (_installedApps.isEmpty) {
      setState(() => _loadingApps = true);
      _installedApps = await PlatformChannelService.getInstalledApps();
      setState(() => _loadingApps = false);
    }

    if (!mounted) return;

    final settings = context.read<SettingsProvider>();
    final currentApps = settings.selectedApps;
    final availableApps = _installedApps
        .where((app) => !currentApps.contains(app['package']))
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return _AddAppBottomSheet(
          availableApps: availableApps,
          onAppSelected: (packageName, appName) {
            final newApps = List<String>.from(settings.selectedApps)
              ..add(packageName);
            final newMapping = Map<String, String>.from(settings.appNameMapping)
              ..[packageName] = appName;
            settings.updateSelectedApps(newApps);
            settings.updateAppNameMapping(newMapping);
            Navigator.pop(ctx);
          },
        );
      },
    );
  }

  void _resetAllTimers() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: Text('Reset All Timers',
            style: Theme.of(context).textTheme.headlineMedium),
        content: Text(
            'This will clear all running snooze timers, task timers, and intentional usage pauses.',
            style: Theme.of(context).textTheme.bodyMedium),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await PlatformChannelService.resetAllTimers();
              Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: const Text('All timers reset'),
                  backgroundColor: AppTheme.cardDark,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ));
              }
            },
            child: Text('Reset', style: TextStyle(color: AppTheme.errorColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationInput(
    BuildContext context, {
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required String hint,
    required int minVal,
    required int maxVal,
    required int fallback,
    required Future<void> Function(int) onSaved,
  }) {
    void save() {
      final text = controller.text.trim();
      int? value = int.tryParse(text);
      if (value == null || value < minVal) {
        value = fallback;
        controller.text = value.toString();
        controller.selection = TextSelection.fromPosition(
            TextPosition(offset: controller.text.length));
      } else if (value > maxVal) {
        value = maxVal;
        controller.text = value.toString();
        controller.selection = TextSelection.fromPosition(
            TextPosition(offset: controller.text.length));
      }
      onSaved(value);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppTheme.cardDark, borderRadius: BorderRadius.circular(12)),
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
                  onChanged: (_) => save(),
                  onSubmitted: (_) => save(),
                ),
              ),
              const SizedBox(width: 10),
              Text('min',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Consumer<SettingsProvider>(
          builder: (context, settings, _) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Timing
                _buildSectionTitle(context, 'TIMING'),
                const SizedBox(height: 12),
                _buildDurationInput(context,
                    title: 'Snooze Duration',
                    subtitle: 'Minutes to pause before showing again',
                    controller: _snoozeController,
                    hint: '10',
                    minVal: 1,
                    maxVal: 300,
                    fallback: 10,
                    onSaved: settings.setSnoozeDuration),
                const SizedBox(height: 12),
                _buildDurationInput(context,
                    title: 'Task Timer',
                    subtitle: 'Minutes given to complete a task',
                    controller: _taskTimerController,
                    hint: '15',
                    minVal: 1,
                    maxVal: 300,
                    fallback: 15,
                    onSaved: settings.setTaskTimerDuration),
                const SizedBox(height: 12),
                _buildDurationInput(context,
                    title: 'Intentional Use Pause',
                    subtitle: 'Minutes detection pauses for intentional usage',
                    controller: _intentionalPauseController,
                    hint: '45',
                    minVal: 1,
                    maxVal: 300,
                    fallback: 45,
                    onSaved: settings.setIntentionalPauseDuration),
                const SizedBox(height: 32),

                // Global vibration
                _buildSectionTitle(context, 'FEEDBACK'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                      color: AppTheme.cardDark,
                      borderRadius: BorderRadius.circular(12)),
                  child: SwitchListTile(
                    title: Text('Vibrate on Interruption',
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(fontSize: 14)),
                    subtitle: Text(
                        'Default for all apps (can override per-app)',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontSize: 12)),
                    value: settings.globalVibrationEnabled,
                    onChanged: (v) => settings.setGlobalVibrationEnabled(v),
                    activeColor: AppTheme.accentColor,
                  ),
                ),
                const SizedBox(height: 32),

                // Monitored Apps
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSectionTitle(context, 'MONITORED APPS'),
                    GestureDetector(
                      onTap: _loadingApps ? null : _showAddAppDialog,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                            color: AppTheme.accentColor,
                            borderRadius: BorderRadius.circular(8)),
                        child: _loadingApps
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.backgroundDark))
                            : const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.add,
                                      size: 16, color: AppTheme.backgroundDark),
                                  SizedBox(width: 4),
                                  Text('Add App',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.backgroundDark)),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap an app to configure per-app settings',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 12),

                if (settings.selectedApps.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      children: [
                        Icon(Icons.apps_outlined,
                            size: 36,
                            color: AppTheme.secondaryColor.withOpacity(0.5)),
                        const SizedBox(height: 12),
                        Text('No apps being monitored',
                            style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  )
                else
                  ...settings.selectedApps.map((pkg) {
                    final name = settings.appNameMapping[pkg] ?? pkg;
                    final config = settings.getAppConfig(pkg);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    AppConfigScreen(packageName: pkg)),
                          );
                        },
                        title: Text(name,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontSize: 14)),
                        subtitle: Text(
                          '${config.usageThresholdMinutes}m threshold · ${config.gracePeriodSeconds}s grace${config.vibrationEnabled ? ' · vibrate' : ''}',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(fontSize: 11),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.chevron_right,
                                color: AppTheme.secondaryColor, size: 20),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline,
                                  color: AppTheme.errorColor, size: 20),
                              onPressed: () => _showRemoveConfirmation(
                                  context, settings, pkg, name),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 32),

                // Developer
                _buildSectionTitle(context, 'DEVELOPER'),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: AppTheme.errorColor.withOpacity(0.2)),
                  ),
                  child: ListTile(
                    leading: Icon(Icons.timer_off_outlined,
                        color: AppTheme.errorColor.withOpacity(0.8), size: 22),
                    title: Text('Reset All Timers',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontSize: 14, color: AppTheme.errorColor)),
                    subtitle: Text(
                        'Clears all snooze, task, and intentional timers',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontSize: 11)),
                    onTap: _resetAllTimers,
                  ),
                ),
                const SizedBox(height: 32),

                // Service restart hint
                Consumer<MonitorServiceProvider>(
                  builder: (context, service, _) {
                    if (service.isRunning) {
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: AppTheme.accentSubtle,
                            borderRadius: BorderRadius.circular(8)),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline,
                                size: 16, color: AppTheme.accentColor),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                  'Restart monitoring from home for changes to take effect.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                          fontSize: 12,
                                          color: AppTheme.accentColor)),
                            ),
                          ],
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
                const SizedBox(height: 32),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showRemoveConfirmation(BuildContext context, SettingsProvider settings,
      String packageName, String appName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: Text('Remove $appName?',
            style: Theme.of(context).textTheme.headlineMedium),
        content: Text('This app will no longer be monitored.',
            style: Theme.of(context).textTheme.bodyMedium),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final newApps = List<String>.from(settings.selectedApps)
                ..remove(packageName);
              final newMapping =
                  Map<String, String>.from(settings.appNameMapping)
                    ..remove(packageName);
              settings.updateSelectedApps(newApps);
              settings.updateAppNameMapping(newMapping);
              Navigator.pop(ctx);
            },
            child: Text('Remove', style: TextStyle(color: AppTheme.errorColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(title,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
            color: AppTheme.secondaryColor));
  }
}

class _AddAppBottomSheet extends StatefulWidget {
  final List<Map<String, String>> availableApps;
  final Function(String packageName, String appName) onAppSelected;

  const _AddAppBottomSheet(
      {required this.availableApps, required this.onAppSelected});

  @override
  State<_AddAppBottomSheet> createState() => _AddAppBottomSheetState();
}

class _AddAppBottomSheetState extends State<_AddAppBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, String>> _filteredApps = [];

  @override
  void initState() {
    super.initState();
    _filteredApps = widget.availableApps;
    _searchController.addListener(_filterApps);
  }

  void _filterApps() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredApps = widget.availableApps;
      } else {
        _filteredApps = widget.availableApps.where((app) {
          final name = (app['name'] ?? '').toLowerCase();
          final pkg = (app['package'] ?? '').toLowerCase();
          return name.contains(query) || pkg.contains(query);
        }).toList();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppTheme.dividerColor,
                    borderRadius: BorderRadius.circular(2))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Text('Add Distracting App',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const Spacer(),
                  IconButton(
                      icon: const Icon(Icons.close,
                          color: AppTheme.secondaryColor),
                      onPressed: () => Navigator.pop(context)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: TextField(
                controller: _searchController,
                style: Theme.of(context).textTheme.bodyLarge,
                decoration: InputDecoration(
                  hintText: 'Search apps...',
                  hintStyle: TextStyle(color: AppTheme.secondaryColor),
                  prefixIcon: const Icon(Icons.search,
                      color: AppTheme.secondaryColor, size: 20),
                  filled: true,
                  fillColor: AppTheme.cardDark,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _filteredApps.isEmpty
                  ? Center(
                      child: Text('No apps found',
                          style: Theme.of(context).textTheme.bodyMedium))
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _filteredApps.length,
                      itemBuilder: (context, index) {
                        final app = _filteredApps[index];
                        return ListTile(
                          title: Text(app['name'] ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(fontSize: 14)),
                          subtitle: Text(app['package'] ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontSize: 11)),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                                border: Border.all(
                                    color:
                                        AppTheme.accentColor.withOpacity(0.5)),
                                borderRadius: BorderRadius.circular(6)),
                            child: const Text('Add',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.accentColor,
                                    fontWeight: FontWeight.w500)),
                          ),
                          onTap: () => widget.onAppSelected(
                              app['package']!, app['name']!),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
