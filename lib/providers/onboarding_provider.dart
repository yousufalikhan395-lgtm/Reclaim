import 'package:flutter/material.dart';
import 'package:reclaim/constants/app_constants.dart';
import 'package:reclaim/services/storage_service.dart';

class OnboardingProvider extends ChangeNotifier {
  final StorageService _storage;

  int _currentPage = 0;
  List<String> _selectedApps = [];
  Map<String, String> _appNameMapping = {};

  OnboardingProvider(this._storage) {
    _selectedApps = List.from(_storage.selectedApps);
    _appNameMapping = Map.from(_storage.appNameMapping);

    // Initialize default apps if empty
    if (_selectedApps.isEmpty) {
      for (final app in AppConstants.defaultDistractingApps) {
        _selectedApps.add(app['package']!);
        _appNameMapping[app['package']!] = app['name']!;
      }
    }
  }

  int get currentPage => _currentPage;
  List<String> get selectedApps => _selectedApps;
  Map<String, String> get appNameMapping => _appNameMapping;
  bool get isOnboardingComplete => _storage.isOnboardingComplete;

  void setPage(int page) {
    _currentPage = page;
    notifyListeners();
  }

  void toggleApp(String packageName, String appName) {
    if (_selectedApps.contains(packageName)) {
      _selectedApps.remove(packageName);
      _appNameMapping.remove(packageName);
    } else {
      _selectedApps.add(packageName);
      _appNameMapping[packageName] = appName;
    }
    notifyListeners();
  }

  void addCustomApp(String packageName, String appName) {
    if (!_selectedApps.contains(packageName)) {
      _selectedApps.add(packageName);
      _appNameMapping[packageName] = appName;
      notifyListeners();
    }
  }

  void removeApp(String packageName) {
    _selectedApps.remove(packageName);
    _appNameMapping.remove(packageName);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await _storage.setSelectedApps(_selectedApps);
    await _storage.setAppNameMapping(_appNameMapping);
    await _storage.setOnboardingComplete(true);
    notifyListeners();
  }
}
