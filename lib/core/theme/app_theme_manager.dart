import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppThemeManager {
  AppThemeManager._();

  static const String _themeKey = 'sebgo_dark_mode';

  static Future<ThemeMode> loadThemeMode() async {
    final preferences = await SharedPreferences.getInstance();

    final isDark = preferences.getBool(_themeKey) ?? false;

    return isDark ? ThemeMode.dark : ThemeMode.light;
  }

  static Future<void> saveThemeMode(ThemeMode mode) async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.setBool(
      _themeKey,
      mode == ThemeMode.dark,
    );
  }
}
