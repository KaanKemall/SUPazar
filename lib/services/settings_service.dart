import 'package:shared_preferences/shared_preferences.dart';

/// Small user settings saved on the device with Shared Preferences,
/// so they are restored when the app is reopened.
class SettingsService {
  static const String _homeCategoryKey = 'home_category';

  /// The category filter last chosen on the Home screen ("" means All).
  Future<String?> loadHomeCategory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_homeCategoryKey);
  }

  Future<void> saveHomeCategory(String? categoryName) async {
    final prefs = await SharedPreferences.getInstance();
    if (categoryName == null) {
      await prefs.remove(_homeCategoryKey);
    } else {
      await prefs.setString(_homeCategoryKey, categoryName);
    }
  }
}
