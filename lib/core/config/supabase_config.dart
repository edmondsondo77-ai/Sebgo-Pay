import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  SupabaseConfig._();

  static const String url = 'https://ectruwhkrwnnzmpnyiue.supabase.co';

  static const String publishableKey =
      'sb_publishable_F1-nihDsVcCYFLfPcjImog_zXldZjew';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: url,
      publishableKey: publishableKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
