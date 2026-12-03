import 'package:sebgo_pay/features/customer/data/datasources/customer_remote_datasource.dart';
import 'package:sebgo_pay/features/customer/domain/entities/customer_profile.dart';
import 'package:sebgo_pay/features/customer/domain/repositories/customer_repository.dart';

/// Implémentation concrète du contrat CustomerRepository.
class CustomerRepositoryImpl implements CustomerRepository {
  final CustomerRemoteDataSource _remoteDataSource;

  CustomerRepositoryImpl(this._remoteDataSource);

  @override
  Future<CustomerProfile?> getCurrentCustomerProfile() {
    return _remoteDataSource.getCurrentCustomerProfile();
  }

  @override
  Future<void> completeCustomerRegistration({
    required String fullName,
    required String countryCode,
    required String currency,
    required String pin,
  }) {
    return _remoteDataSource.completeCustomerRegistration(
      fullName: fullName,
      countryCode: countryCode,
      currency: currency,
      pin: pin,
    );
  }
}
