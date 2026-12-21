import 'package:supabase_flutter/supabase_flutter.dart';

/// Déclenche le test FCM via l'Edge Function protégée push-test.
///
/// L'identité utilisateur est déduite du JWT Supabase côté serveur.
/// Aucun identifiant utilisateur ni FID n'est transmis par le client.
class PushTestRemoteDataSource {
  final SupabaseClient _client;

  PushTestRemoteDataSource(this._client);

  Future<void> send() async {
    final response = await _client.functions.invoke(
      'push-test',
      body: <String, dynamic>{},
    );

    if (response.status < 200 || response.status >= 300) {
      throw StateError('Échec de la demande de test FCM.');
    }
  }
}
