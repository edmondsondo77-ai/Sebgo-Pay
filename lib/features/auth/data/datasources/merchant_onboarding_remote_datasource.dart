import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';

/// Source distante dédiée aux demandes d'onboarding marchand.
class MerchantOnboardingRemoteDataSource {
  final SupabaseClient _client;

  MerchantOnboardingRemoteDataSource(this._client);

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

  /// Vérifie si l'utilisateur possède un onboarding marchand approuvé.
  ///
  /// Une demande PENDING ne doit pas être considérée comme approuvée.
  Future<bool> isMerchantOnboardingComplete() {
    return _execute(() async {
      final result = await _client.rpc(
        'is_merchant_onboarding_complete',
      );

      if (result is bool) return result;

      throw const ServerException(
        'Réponse invalide de is_merchant_onboarding_complete.',
        code: 'INVALID_RPC_RESPONSE',
      );
    });
  }

  /// Soumet une demande marchand sans modifier le PIN personnel.
  Future<String> completeMerchantOnboarding({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) {
    return _execute(() async {
      final result = await _client.rpc(
        'complete_merchant_onboarding',
        params: {
          'p_business_name': businessName,
          'p_business_type': businessType,
          'p_registration_number': registrationNumber,
          'p_business_description': businessDescription,
        },
      );

      if (result is String && result.isNotEmpty) return result;

      throw const ServerException(
        'Impossible de récupérer l’identifiant de la demande marchand.',
        code: 'INVALID_ONBOARDING_RESPONSE',
      );
    });
  }
}
