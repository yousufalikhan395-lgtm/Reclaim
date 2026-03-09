import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/constants/app_theme.dart';
import 'package:reclaim/providers/onboarding_provider.dart';
import 'package:reclaim/screens/onboarding/onboarding_screen.dart';
import 'package:reclaim/screens/home/home_screen.dart';
import 'package:reclaim/screens/interruption/interruption_screen.dart';
import 'package:reclaim/screens/check_in/check_in_screen.dart';
import 'package:reclaim/screens/reflection/reflection_screen.dart';

class ReclaimApp extends StatefulWidget {
  const ReclaimApp({super.key});

  @override
  State<ReclaimApp> createState() => _ReclaimAppState();
}

class _ReclaimAppState extends State<ReclaimApp> {
  static const MethodChannel _channel =
      MethodChannel('com.reclaim.app/monitor');

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Listen for route pushes from native side
    _channel.setMethodCallHandler(_handleNativeCall);
    // Check if app was launched with a route
    _checkInitialRoute();
  }

  Future<void> _checkInitialRoute() async {
    try {
      final String? route = await _channel.invokeMethod('getInitialRoute');
      if (route != null && route.isNotEmpty) {
        // Small delay to let the navigator settle
        await Future.delayed(const Duration(milliseconds: 500));
        _navigateToRoute(route);
      }
    } catch (e) {
      // No initial route or channel not ready yet
    }
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'navigateToRoute':
        final String route = call.arguments as String;
        _navigateToRoute(route);
        break;
    }
  }

  void _navigateToRoute(String route) {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;

    switch (route) {
      case '/interruption':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const InterruptionScreen(),
          ),
        );
        break;
      case '/check_in':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const CheckInScreen(),
          ),
        );
        break;
      case '/reflection':
        navigator.push(
          MaterialPageRoute(
            builder: (_) => const ReflectionScreen(),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reclaim',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      navigatorKey: _navigatorKey,
      home: Consumer<OnboardingProvider>(
        builder: (context, onboarding, _) {
          if (onboarding.isOnboardingComplete) {
            return const HomeScreen();
          }
          return const OnboardingScreen();
        },
      ),
    );
  }
}
