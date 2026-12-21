import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';

/// Accès distant au registre des installations Firebase.
///
/// L'identité du compte n'est jamais fournie par le client :
/// l'Edge Function la déduit du JWT Supabase vérifié.
class PushInstallationRemoteDataSource {
  final SupabaseClient _client;

  PushInstallationRemoteDataSource(this._client);

  Future<void> register({
    required String fid,
    required String platform,
  }) {
    return _invoke({
      'operation': 'register',
      'fid': fid,
      'platform': platform,
    });
  }

  Future<void> unregister({required String fid}) {
    return _invoke({
      'operation': 'unregister',
      'fid': fid,
    });
  }

  Future<void> unregisterAll() {
    return _invoke({
      'operation': 'unregister_all',
    });
  }

  Future<void> _invoke(Map<String, dynamic> body) async {
    try {
      await _client.functions.invoke(
        'push-installation',
        body: body,
      );
    } on FunctionException catch (error) {
      throw ServerException(
        'Échec de synchronisation de l’installation push.',
        code: error.status.toString(),
        cause: error,
      );
    } on AuthException catch (error) {
      throw AuthenticationException(
        error.message,
        cause: error,
      );
    }
  }
}
