import 'package:flutter/foundation.dart';

import '../models/category.dart';
import '../services/settings_service.dart';

/// User settings that survive an app restart (saved with Shared Preferences).
/// Right now: the category filter chosen on the Home screen.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({SettingsService? service})
    : _service = service ?? SettingsService();

  final SettingsService _service;
  ListingCategory? _homeCategory;

  ListingCategory? get homeCategory => _homeCategory;

  /// Called once at startup, before the first screen is shown.
  Future<void> load() async {
    try {
      final name = await _service.loadHomeCategory();
      _homeCategory = name == null ? null : ListingCategory.fromName(name);
    } catch (e) {
      debugPrint('Could not load settings: $e');
    }
    notifyListeners();
  }

  Future<void> setHomeCategory(ListingCategory? category) async {
    _homeCategory = category;
    notifyListeners();
    try {
      await _service.saveHomeCategory(category?.name);
    } catch (e) {
      debugPrint('Could not save settings: $e');
    }
  }
}
