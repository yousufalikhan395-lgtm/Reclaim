import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:reclaim/app.dart';
import 'package:reclaim/providers/onboarding_provider.dart';
import 'package:reclaim/providers/task_provider.dart';
import 'package:reclaim/providers/settings_provider.dart';
import 'package:reclaim/providers/service_provider.dart';
import 'package:reclaim/services/storage_service.dart';
import 'package:reclaim/services/summary_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  final storageService = StorageService();
  await storageService.init();

  final summaryService = SummaryService(storageService);
  // Clean up old summaries
  await summaryService.cleanup();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => OnboardingProvider(storageService),
        ),
        ChangeNotifierProvider(
          create: (_) => TaskProvider(storageService),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(storageService),
        ),
        ChangeNotifierProvider(
          create: (_) => MonitorServiceProvider(),
        ),
        Provider<SummaryService>.value(value: summaryService),
      ],
      child: const ReclaimApp(),
    ),
  );
}
