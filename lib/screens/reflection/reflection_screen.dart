import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reclaim/constants/app_constants.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/constants/reflection_messages.dart';

class ReflectionScreen extends StatefulWidget {
  const ReflectionScreen({super.key});

  @override
  State<ReflectionScreen> createState() => _ReflectionScreenState();
}

class _ReflectionScreenState extends State<ReflectionScreen>
    with SingleTickerProviderStateMixin {
  late String _message;
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _message = ReflectionMessages.getRandomMessage();

    _animController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeIn,
    );
    _animController.forward();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Auto-dismiss
    Future.delayed(
      Duration(seconds: AppConstants.reflectionDismissSeconds),
      () {
        if (mounted) {
          _animController.reverse().then((_) {
            if (mounted) {
              Navigator.of(context).pop();
            }
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                _message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 26,
                      fontWeight: FontWeight.w300,
                      height: 1.4,
                      color: AppTheme.primaryColor.withOpacity(0.9),
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
