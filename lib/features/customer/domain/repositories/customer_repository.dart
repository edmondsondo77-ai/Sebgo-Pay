import 'package:sebgo_pay/features/customer/domain/entities/customer_profile.dart';

/// Contrat métier d'accès aux données du client.
abstract class CustomerRepository {
  Future<CustomerProfile?> getCurrentCustomerProfile();

  Future<void> completeCustomerRegistration({
    required String fullName,
    required String countryCode,
    required String currency,
    required String pin,
  });
}
