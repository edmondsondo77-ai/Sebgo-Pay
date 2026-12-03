import 'package:sebgo_pay/features/customer/domain/repositories/customer_repository.dart';

/// Enregistre l'identité du client et configure son PIN unique.
class CompleteCustomerRegistrationUseCase {
  final CustomerRepository _repository;

  const CompleteCustomerRegistrationUseCase(this._repository);

  Future<void> call({
    required String fullName,
    required String countryCode,
    required String currency,
    required String pin,
  }) {
    return _repository.completeCustomerRegistration(
      fullName: fullName,
      countryCode: countryCode,
      currency: currency,
      pin: pin,
    );
  }
}
