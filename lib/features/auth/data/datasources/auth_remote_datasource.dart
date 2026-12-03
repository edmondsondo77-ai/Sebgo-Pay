import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';

/// Source distante responsable des opérations d'authentification
/// et de récupération des profils dans Supabase.
class AuthRemoteDataSource {
  final SupabaseClient _client;

  AuthRemoteDataSource(this._client);

  /// Centralise la traduction des erreurs Supabase en exceptions applicatives.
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

  /// Envoie un code OTP par SMS.
  Future<void> sendOtp({
    required String phone,
    required bool shouldCreateUser,
  }) {
    return _execute(() async {
      await _client.auth.signInWithOtp(
        phone: phone,
        shouldCreateUser: shouldCreateUser,
      );
    });
  }

  /// Vérifie le code OTP et établit une session.
  Future<bool> verifyOtp({
    required String phone,
    required String token,
  }) {
    return _execute(() async {
      final response = await _client.auth.verifyOTP(
        phone: phone,
        token: token,
        type: OtpType.sms,
      );

      return response.session != null && response.user != null;
    });
  }

  /// Vérifie si une session utilisateur est active.
  Future<bool> hasActiveSession() async {
    final session = _client.auth.currentSession;
    final user = _client.auth.currentUser;

    return session != null && user != null;
  }

  /// Récupère le rôle de l'utilisateur connecté.
  Future<String?> getCurrentUserRole() {
    return _execute(() async {
      final user = _client.auth.currentUser;

      if (user == null) {
        return null;
      }

      final profile = await _client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();

      return profile?['role']?.toString().trim().toLowerCase();
    });
  }

  Future<bool> isCurrentUserActive() {
    return _execute(() async {
      final user = _client.auth.currentUser;

      if (user == null) {
        return false;
      }

      final profile = await _client
          .from('profiles')
          .select('is_active')
          .eq('id', user.id)
          .maybeSingle();

      return profile?['is_active'] == true;
    });
  }

  /// Déconnecte l'utilisateur actuellement connecté.
  Future<void> signOut() {
    return _execute(() async {
      await _client.auth.signOut();
    });
  }

  /// Vérifie si l'utilisateur possède un onboarding marchand approuvé.
  ///
  /// Une demande PENDING ne doit pas être considérée comme approuvée.
  Future<bool> isMerchantOnboardingComplete() {
    return _execute(() async {
      final result = await _client.rpc(
        'is_merchant_onboarding_complete',
      );

      if (result is bool) {
        return result;
      }

      throw const ServerException(
        'Réponse invalide de is_merchant_onboarding_complete.',
        code: 'INVALID_RPC_RESPONSE',
      );
    });
  }

  /// Vérifie le PIN du marchand connecté.

  /// Vérifie le PIN personnel du compte connecté.
  ///
  /// Le nom de la fonction RPC Supabase reste temporairement
  /// verify_merchant_pin pendant la migration Flutter.
  Future<bool> verifyAccountPin({
    required String pin,
  }) {
    return _execute(() async {
      final result = await _client.rpc(
        'verify_merchant_pin',
        params: {
          'p_pin': pin,
        },
      );

      if (result is bool) {
        return result;
      }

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

      if (result is bool) {
        return result;
      }

      throw const ServerException(
        'Réponse invalide de has_account_pin_configured.',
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

      if (result is String && result.isNotEmpty) {
        return result;
      }

      throw const ServerException(
        'Impossible de récupérer l’identifiant de la demande marchand.',
        code: 'INVALID_ONBOARDING_RESPONSE',
      );
    });
  }
}
