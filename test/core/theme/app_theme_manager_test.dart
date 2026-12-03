import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sebgo_pay/core/theme/app_theme_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppThemeManager', () {
    test('charge le theme clair par defaut', () async {
      final themeMode = await AppThemeManager.loadThemeMode();

      expect(themeMode, ThemeMode.light);
    });

    test('charge le theme sombre lorsqu il est enregistre', () async {
      SharedPreferences.setMockInitialValues({
        'sebgo_dark_mode': true,
      });

      final themeMode = await AppThemeManager.loadThemeMode();

      expect(themeMode, ThemeMode.dark);
    });

    test('enregistre le theme sombre', () async {
      await AppThemeManager.saveThemeMode(ThemeMode.dark);

      final preferences = await SharedPreferences.getInstance();

      expect(preferences.getBool('sebgo_dark_mode'), isTrue);
    });

    test('enregistre le theme clair', () async {
      await AppThemeManager.saveThemeMode(ThemeMode.light);

      final preferences = await SharedPreferences.getInstance();

      expect(preferences.getBool('sebgo_dark_mode'), isFalse);
    });
  });
}
