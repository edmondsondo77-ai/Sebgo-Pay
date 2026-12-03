import 'package:sebgo_pay/features/auth/data/datasources/auth_session_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';

/// Implémentation du contrat de session et d'authentification.
class AuthSessionRepositoryImpl implements AuthSessionRepository {
  final AuthSessionRemoteDataSource _remoteDataSource;

  AuthSessionRepositoryImpl(this._remoteDataSource);

  @override
  Future<void> sendOtp({
    required String phone,
    required bool shouldCreateUser,
  }) {
    return _remoteDataSource.sendOtp(
      phone: phone,
      shouldCreateUser: shouldCreateUser,
    );
  }

  @override
  Future<bool> verifyOtp({
    required String phone,
    required String token,
  }) {
    return _remoteDataSource.verifyOtp(
      phone: phone,
      token: token,
    );
  }

  @override
  Future<bool> hasActiveSession() {
    return _remoteDataSource.hasActiveSession();
  }

  @override
  Future<String?> getCurrentUserRole() {
    return _remoteDataSource.getCurrentUserRole();
  }

  @override
  Future<bool> isCurrentUserActive() {
    return _remoteDataSource.isCurrentUserActive();
  }

  @override
  Future<void> signOut() {
    return _remoteDataSource.signOut();
  }
}
