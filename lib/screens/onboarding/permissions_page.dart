import 'package:flutter/material.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/services/platform_channel_service.dart';

class PermissionsPage extends StatefulWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const PermissionsPage({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage>
    with WidgetsBindingObserver {
  bool _usageStats = false;
  bool _overlay = false;
  bool _notification = false;
  bool _batteryOptimization = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    _usageStats = await PlatformChannelService.hasUsageStatsPermission();
    _overlay = await PlatformChannelService.hasOverlayPermission();
    _notification = await PlatformChannelService.hasNotificationPermission();
    _batteryOptimization =
        await PlatformChannelService.isBatteryOptimizationExempt();

    if (mounted) setState(() {});
  }

  bool get _canProceed => _usageStats && _overlay;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(
            'Permissions',
            style: Theme.of(context).textTheme.displayMedium,
          ),
          const SizedBox(height: 12),
          Text(
            'Reclaim needs these to work in the background and show interruptions.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 40),
          _buildPermissionTile(
            context,
            title: 'Usage Access',
            subtitle: 'To detect which apps you\'re using',
            granted: _usageStats,
            required_: true,
            onRequest: () async {
              await PlatformChannelService.requestUsageStatsPermission();
            },
          ),
          const SizedBox(height: 16),
          _buildPermissionTile(
            context,
            title: 'Display Over Other Apps',
            subtitle: 'To show the interruption screen',
            granted: _overlay,
            required_: true,
            onRequest: () async {
              await PlatformChannelService.requestOverlayPermission();
            },
          ),
          const SizedBox(height: 16),
          _buildPermissionTile(
            context,
            title: 'Notifications',
            subtitle: 'For the background monitoring service',
            granted: _notification,
            required_: false,
            onRequest: () async {
              await PlatformChannelService.requestNotificationPermission();
            },
          ),
          const SizedBox(height: 16),
          _buildPermissionTile(
            context,
            title: 'Battery Optimization',
            subtitle: 'To keep monitoring active reliably',
            granted: _batteryOptimization,
            required_: false,
            onRequest: () async {
              await PlatformChannelService
                  .requestBatteryOptimizationExemption();
            },
          ),
          const Spacer(),
          if (!_canProceed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Usage Access and Overlay permissions are required.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.accentColor,
                      fontSize: 12,
                    ),
              ),
            ),
          Row(
            children: [
              TextButton(
                onPressed: widget.onBack,
                child: const Text('Back'),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: _canProceed ? widget.onNext : null,
                child: const Text('Continue'),
              ),
            ],
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildPermissionTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool granted,
    required bool required_,
    required VoidCallback onRequest,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: granted
              ? AppTheme.accentColor.withOpacity(0.3)
              : AppTheme.dividerColor,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Row(
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 14,
                  ),
            ),
            if (required_) ...[
              const SizedBox(width: 6),
              Text(
                '*',
                style: TextStyle(
                  color: AppTheme.accentColor,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 12,
              ),
        ),
        trailing: granted
            ? const Icon(
                Icons.check_circle,
                color: AppTheme.accentColor,
                size: 22,
              )
            : OutlinedButton(
                onPressed: onRequest,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
                child: const Text('Grant', style: TextStyle(fontSize: 12)),
              ),
      ),
    );
  }
}
