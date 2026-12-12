import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebgo_pay/core/theme/app_theme.dart';

void main() {
  group('AppTheme', () {
    test('configure le thème clair Modern Blue', () {
      expect(AppTheme.light.useMaterial3, isTrue);
      expect(AppTheme.light.colorScheme.brightness, Brightness.light);
      expect(AppTheme.light.colorScheme.primary, AppTheme.primaryBlue);
      expect(
        AppTheme.light.scaffoldBackgroundColor,
        AppTheme.lightBackground,
      );
    });

    test('configure le thème sombre Modern Blue', () {
      expect(AppTheme.dark.useMaterial3, isTrue);
      expect(AppTheme.dark.colorScheme.brightness, Brightness.dark);
      expect(AppTheme.dark.colorScheme.primary, AppTheme.primaryBlue);
      expect(
        AppTheme.dark.scaffoldBackgroundColor,
        AppTheme.darkBackground,
      );
    });

    test('conserve deux configurations distinctes', () {
      expect(
        AppTheme.light.colorScheme.brightness,
        isNot(AppTheme.dark.colorScheme.brightness),
      );
    });
  });
}
