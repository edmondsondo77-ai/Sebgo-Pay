import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'package:sebgo_pay/core/config/supabase_config.dart';
import 'package:sebgo_pay/core/theme/app_theme_manager.dart';
import 'package:sebgo_pay/app/sebgo_app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    usePathUrlStrategy();
  }

  await SupabaseConfig.initialize();

  final initialThemeMode = await AppThemeManager.loadThemeMode();

  runApp(
    SebGoApp(
      initialThemeMode: initialThemeMode,
    ),
  );
}
