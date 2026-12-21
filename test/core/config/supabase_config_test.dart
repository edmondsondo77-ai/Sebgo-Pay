import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/config/supabase_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SupabaseConfig', () {
    test('expose une URL et une cle publique renseignees', () {
      expect(SupabaseConfig.environment, AppEnvironment.local);
      expect(SupabaseConfig.url, 'http://127.0.0.1:54321');
      expect(SupabaseConfig.publishableKey, isNotEmpty);
    });

    test('initialise et expose le client Supabase', () async {
      SharedPreferences.setMockInitialValues({});

      await SupabaseConfig.initialize();

      expect(SupabaseConfig.client, isA<SupabaseClient>());
      expect(
        SupabaseConfig.client,
        same(Supabase.instance.client),
      );
    });
  });
}
