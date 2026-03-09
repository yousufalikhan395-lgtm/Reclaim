import 'dart:math';

class ReflectionMessages {
  static const List<String> messages = [
    'You chose comfort over growth.',
    'You had the time. You didn\'t use it.',
    'This moment won\'t return.',
    'The version of you that starts now\nis different from the one that waits.',
    'Comfort is the enemy of progress.',
    'What could you have done\nin those minutes?',
    'You already know the answer.',
    'Time spent is time gone.',
    'Awareness is the first step.\nYou\'re here now.',
    'The drift was unconscious.\nThis moment is not.',
  ];

  static String getRandomMessage() {
    final random = Random();
    return messages[random.nextInt(messages.length)];
  }
}
