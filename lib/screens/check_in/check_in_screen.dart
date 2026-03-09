import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/screens/reflection/reflection_screen.dart';
import 'package:reclaim/services/platform_channel_service.dart';
import 'package:reclaim/services/summary_service.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
        duration: const Duration(milliseconds: 600), vsync: this);
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
    _fadeController.forward();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Gentle vibration
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _onDone() {
    context.read<SummaryService>().recordTaskCompleted();
    PlatformChannelService.closeOverlay();
    Navigator.of(context).pop();
  }

  void _onDidnt() {
    context.read<SummaryService>().recordTaskSkipped();
    PlatformChannelService.closeOverlay();
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ReflectionScreen()));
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  Text('Did you do it?',
                      style: Theme.of(context)
                          .textTheme
                          .displayLarge
                          ?.copyWith(fontSize: 32)),
                  const SizedBox(height: 64),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                        onPressed: _onDone, child: const Text('Done')),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _onDidnt,
                      style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.dividerColor)),
                      child: const Text('Didn\'t Do It'),
                    ),
                  ),
                  const Spacer(flex: 3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
