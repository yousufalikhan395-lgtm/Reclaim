import 'package:flutter/material.dart';
import 'package:reclaim/constants/app_theme.dart';

class ExplanationPage extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onBack;

  const ExplanationPage({
    super.key,
    required this.onNext,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 1),
          Text(
            'How it works',
            style: Theme.of(context).textTheme.displayMedium,
          ),
          const SizedBox(height: 40),
          _buildStep(
            context,
            '01',
            'Detect drift',
            'We notice when you\'re scrolling mindlessly through apps.',
          ),
          const SizedBox(height: 32),
          _buildStep(
            context,
            '02',
            'Interrupt gently',
            'A full-screen prompt appears asking you to make a conscious choice.',
          ),
          const SizedBox(height: 32),
          _buildStep(
            context,
            '03',
            'Reflect honestly',
            'After your choice, a moment of honest reflection. No judgment.',
          ),
          const Spacer(flex: 2),
          Row(
            children: [
              TextButton(
                onPressed: onBack,
                child: const Text('Back'),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: onNext,
                child: const Text('Continue'),
              ),
            ],
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildStep(
    BuildContext context,
    String number,
    String title,
    String description,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.accentColor,
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
