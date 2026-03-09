import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_constants.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/providers/onboarding_provider.dart';
import 'package:reclaim/services/platform_channel_service.dart';

class AppSelectionPage extends StatefulWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const AppSelectionPage({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<AppSelectionPage> createState() => _AppSelectionPageState();
}

class _AppSelectionPageState extends State<AppSelectionPage> {
  List<Map<String, String>> _installedApps = [];
  bool _showingInstalled = false;
  bool _loading = false;

  Future<void> _loadInstalledApps() async {
    setState(() => _loading = true);
    _installedApps = await PlatformChannelService.getInstalledApps();
    setState(() {
      _loading = false;
      _showingInstalled = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(
            'Distracting Apps',
            style: Theme.of(context).textTheme.displayMedium,
          ),
          const SizedBox(height: 12),
          Text(
            'Select apps that pull you into mindless scrolling.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Expanded(
            child: _showingInstalled
                ? _buildInstalledAppsList(onboarding)
                : _buildDefaultAppsList(onboarding),
          ),
          if (!_showingInstalled)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: TextButton.icon(
                  icon: _loading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.secondaryColor,
                          ),
                        )
                      : const Icon(Icons.add, size: 18),
                  label: const Text('Add from installed apps'),
                  onPressed: _loading ? null : _loadInstalledApps,
                ),
              ),
            ),
          if (_showingInstalled)
            Center(
              child: TextButton(
                onPressed: () => setState(() => _showingInstalled = false),
                child: const Text('Back to defaults'),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton(
                onPressed: widget.onBack,
                child: const Text('Back'),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed:
                    onboarding.selectedApps.isNotEmpty ? widget.onNext : null,
                child: const Text('Continue'),
              ),
            ],
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildDefaultAppsList(OnboardingProvider onboarding) {
    return ListView.builder(
      itemCount: AppConstants.defaultDistractingApps.length,
      itemBuilder: (context, index) {
        final app = AppConstants.defaultDistractingApps[index];
        final isSelected = onboarding.selectedApps.contains(app['package']);

        return _buildAppTile(
          name: app['name']!,
          packageName: app['package']!,
          isSelected: isSelected,
          onToggle: () => onboarding.toggleApp(app['package']!, app['name']!),
        );
      },
    );
  }

  Widget _buildInstalledAppsList(OnboardingProvider onboarding) {
    return ListView.builder(
      itemCount: _installedApps.length,
      itemBuilder: (context, index) {
        final app = _installedApps[index];
        final isSelected = onboarding.selectedApps.contains(app['package']);

        return _buildAppTile(
          name: app['name']!,
          packageName: app['package']!,
          isSelected: isSelected,
          onToggle: () => onboarding.toggleApp(app['package']!, app['name']!),
        );
      },
    );
  }

  Widget _buildAppTile({
    required String name,
    required String packageName,
    required bool isSelected,
    required VoidCallback onToggle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected ? AppTheme.accentSubtle : AppTheme.cardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? AppTheme.accentColor.withOpacity(0.3)
              : Colors.transparent,
        ),
      ),
      child: ListTile(
        title: Text(
          name,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 14,
              ),
        ),
        subtitle: Text(
          packageName,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 11,
              ),
        ),
        trailing: isSelected
            ? const Icon(Icons.check_circle,
                color: AppTheme.accentColor, size: 22)
            : const Icon(Icons.circle_outlined,
                color: AppTheme.secondaryColor, size: 22),
        onTap: onToggle,
      ),
    );
  }
}
