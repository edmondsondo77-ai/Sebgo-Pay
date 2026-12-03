import 'package:sebgo_pay/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/auth_repository.dart';

/// Implémentation concrète du contrat AuthRepository.
///
/// Cette classe appartient à la couche Data.
/// Elle délègue les opérations à AuthRemoteDataSource.
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl(this._remoteDataSource);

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

  @override
  Future<bool> isMerchantOnboardingComplete() {
    return _remoteDataSource.isMerchantOnboardingComplete();
  }

  @override
  Future<bool> verifyAccountPin({
    required String pin,
  }) {
    return _remoteDataSource.verifyAccountPin(pin: pin);
  }

  @override
  Future<bool> hasAccountPinConfigured() {
    return _remoteDataSource.hasAccountPinConfigured();
  }

  @override
  Future<String> completeMerchantOnboarding({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) {
    return _remoteDataSource.completeMerchantOnboarding(
      businessName: businessName,
      businessType: businessType,
      registrationNumber: registrationNumber,
      businessDescription: businessDescription,
    );
  }
}
