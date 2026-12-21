import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/core/notifications/domain/services/push_installation_lifecycle.dart';

/// Source distante dédiée à la session et à l'authentification.
class AuthSessionRemoteDataSource {
  final SupabaseClient _client;
  final PushInstallationLifecycle? _pushInstallationLifecycle;

  AuthSessionRemoteDataSource(
    this._client, {
    PushInstallationLifecycle? pushInstallationLifecycle,
  }) : _pushInstallationLifecycle = pushInstallationLifecycle;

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

  Future<bool> verifyOtp({
    required String phone,
    required String token,
  }) {
    return _execute(() async {
      final currentSession = _client.auth.currentSession;
      final currentUser = _client.auth.currentUser;

      if (currentSession != null || currentUser != null) {
        final currentPhone = currentUser?.phone?.trim();
        final requestedPhone = phone.trim();

        if (currentSession == null ||
            currentUser == null ||
            currentPhone == null ||
            currentPhone.isEmpty ||
            requestedPhone.isEmpty ||
            currentPhone != requestedPhone) {
          throw const AuthenticationException(
            'Une autre session est déjà active. Déconnectez-vous '
            'avant de vous connecter avec un autre compte.',
            code: 'ACTIVE_SESSION_PHONE_MISMATCH',
          );
        }
      }

      final response = await _client.auth.verifyOTP(
        phone: phone,
        token: token,
        type: OtpType.sms,
      );

      return response.session != null && response.user != null;
    });
  }

  Future<bool> hasActiveSession() async {
    final session = _client.auth.currentSession;
    final user = _client.auth.currentUser;

    return session != null && user != null;
  }

  Future<String?> getCurrentUserRole() {
    return _execute(() async {
      final user = _client.auth.currentUser;

      if (user == null) return null;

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

      if (user == null) return false;

      final profile = await _client
          .from('profiles')
          .select('is_active')
          .eq('id', user.id)
          .maybeSingle();

      return profile?['is_active'] == true;
    });
  }

  Future<void> signOut() {
    return _execute(() async {
      // Dissocier les installations avant de supprimer la session JWT.
      // En cas d'échec, la déconnexion reste bloquée.
      await _pushInstallationLifecycle?.unregisterAll();
      await _client.auth.signOut();
    });
  }
}
