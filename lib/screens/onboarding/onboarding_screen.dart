import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/providers/onboarding_provider.dart';
import 'package:reclaim/screens/onboarding/welcome_page.dart';
import 'package:reclaim/screens/onboarding/explanation_page.dart';
import 'package:reclaim/screens/onboarding/permissions_page.dart';
import 'package:reclaim/screens/onboarding/app_selection_page.dart';
import 'package:reclaim/screens/onboarding/settings_page.dart';
import 'package:reclaim/screens/home/home_screen.dart';
import 'package:reclaim/constants/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late PageController _pageController;
  final int _totalPages = 5;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    final currentPage = context.read<OnboardingProvider>().currentPage;
    if (currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    _pageController.previousPage(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _completeOnboarding() async {
    final onboarding = context.read<OnboardingProvider>();
    await onboarding.completeOnboarding();

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Consumer<OnboardingProvider>(
              builder: (context, provider, _) {
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Row(
                    children: List.generate(_totalPages, (index) {
                      return Expanded(
                        child: Container(
                          height: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: index <= provider.currentPage
                                ? AppTheme.accentColor
                                : AppTheme.dividerColor,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
            // Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (page) {
                  context.read<OnboardingProvider>().setPage(page);
                },
                children: [
                  WelcomePage(onNext: _nextPage),
                  ExplanationPage(onNext: _nextPage, onBack: _previousPage),
                  PermissionsPage(onNext: _nextPage, onBack: _previousPage),
                  AppSelectionPage(onNext: _nextPage, onBack: _previousPage),
                  OnboardingSettingsPage(
                    onComplete: _completeOnboarding,
                    onBack: _previousPage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
