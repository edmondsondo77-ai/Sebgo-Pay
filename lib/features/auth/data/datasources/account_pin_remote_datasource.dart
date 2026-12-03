import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';

/// Source distante dédiée au PIN commun du compte.
class AccountPinRemoteDataSource {
  final SupabaseClient _client;

  AccountPinRemoteDataSource(this._client);

  Future<T> _execute<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on AuthException catch (error) {
      throw AuthenticationException(error.message, cause: error);
    } on PostgrestException catch (error) {
      throw ServerException(
        error.message,
        code: error.code,
        cause: error,
      );
    }
  }

  /// Vérifie le PIN personnel du compte connecté.
  ///
  /// Le nom RPC historique est conservé pour compatibilité.
  Future<bool> verifyAccountPin({required String pin}) {
    return _execute(() async {
      final result = await _client.rpc(
        'verify_merchant_pin',
        params: {'p_pin': pin},
      );

      if (result is bool) return result;

      throw const ServerException(
        'Réponse invalide de verify_merchant_pin.',
        code: 'INVALID_RPC_RESPONSE',
      );
    });
  }

  /// Vérifie côté serveur si le compte possède déjà un PIN.
  Future<bool> hasAccountPinConfigured() {
    return _execute(() async {
      final result = await _client.rpc(
        'has_account_pin_configured',
      );

      if (result is bool) return result;

      throw const ServerException(
        'Réponse invalide de has_account_pin_configured.',
        code: 'INVALID_RPC_RESPONSE',
      );
    });
  }
}
