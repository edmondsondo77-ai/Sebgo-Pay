import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/customer/data/models/customer_profile_model.dart';

/// Source distante responsable des opérations de données client.
class CustomerRemoteDataSource {
  final SupabaseClient _client;

  CustomerRemoteDataSource(this._client);

  /// Convertit les erreurs Supabase en exceptions applicatives.
  Future<T> _execute<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on AuthException catch (error) {
      throw AuthenticationException(
        error.message,
        cause: error,
      );
    } on PostgrestException catch (error) {
      throw ServerException(
        error.message,
        code: error.code,
        cause: error,
      );
    }
  }

  /// Récupère le profil du client actuellement connecté.
  ///
  /// Retourne null si aucun utilisateur n'est connecté,
  /// si le profil est absent ou si ses informations sont incomplètes.
  Future<CustomerProfileModel?> getCurrentCustomerProfile() {
    return _execute(() async {
      final user = _client.auth.currentUser;

      if (user == null) {
        return null;
      }

      final profile = await _client
          .from('profiles')
          .select('full_name, country_code, currency')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null) {
        return null;
      }

      final fullName = profile['full_name']?.toString().trim();
      final countryCode = profile['country_code']?.toString().trim();
      final currency = profile['currency']?.toString().trim();

      if (fullName == null ||
          fullName.isEmpty ||
          countryCode == null ||
          countryCode.isEmpty ||
          currency == null ||
          currency.isEmpty) {
        return null;
      }

      return CustomerProfileModel.fromMap(profile);
    });
  }

  /// Enregistre l'identité du client et configure son PIN unique.
  ///
  /// Cette opération conserve la RPC atomique existante.
  Future<void> completeCustomerRegistration({
    required String fullName,
    required String countryCode,
    required String currency,
    required String pin,
  }) {
    return _execute(() async {
      final result = await _client.rpc(
        'complete_customer_registration',
        params: {
          'p_full_name': fullName,
          'p_country_code': countryCode,
          'p_currency': currency,
          'p_pin': pin,
        },
      );

      if (result != true) {
        throw const ServerException(
          'La configuration du compte client n’a pas été confirmée.',
          code: 'CUSTOMER_REGISTRATION_FAILED',
        );
      }
    });
  }
}
