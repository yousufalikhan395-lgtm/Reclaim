import 'package:flutter/material.dart';
import 'package:reclaim/constants/app_theme.dart';

class WelcomePage extends StatelessWidget {
  final VoidCallback onNext;

  const WelcomePage({super.key, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(flex: 2),
          Text(
            'Reclaim',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 48,
                  fontWeight: FontWeight.w200,
                  letterSpacing: 4,
                  color: AppTheme.accentColor,
                ),
          ),
          const SizedBox(height: 24),
          Text(
            'Do something worthwhile\nwith your time.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppTheme.secondaryColor,
                  height: 1.6,
                ),
          ),
          const Spacer(flex: 3),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onNext,
              child: const Text('Begin'),
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}
