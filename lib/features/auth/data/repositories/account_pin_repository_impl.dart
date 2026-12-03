import 'package:sebgo_pay/features/auth/data/datasources/account_pin_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/account_pin_repository.dart';

/// Implémentation du contrat de gestion du PIN du compte.
class AccountPinRepositoryImpl implements AccountPinRepository {
  final AccountPinRemoteDataSource _remoteDataSource;

  AccountPinRepositoryImpl(this._remoteDataSource);

  @override
  Future<bool> verifyAccountPin({required String pin}) {
    return _remoteDataSource.verifyAccountPin(pin: pin);
  }

  @override
  Future<bool> hasAccountPinConfigured() {
    return _remoteDataSource.hasAccountPinConfigured();
  }
}
