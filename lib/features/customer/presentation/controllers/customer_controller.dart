import 'package:sebgo_pay/features/customer/domain/entities/customer_profile.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/complete_customer_registration_usecase.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/get_current_customer_profile_usecase.dart';

/// Coordonne les opérations de présentation propres au client.
class CustomerController {
  final GetCurrentCustomerProfileUseCase _getCurrentCustomerProfileUseCase;
  final CompleteCustomerRegistrationUseCase
      _completeCustomerRegistrationUseCase;

  CustomerController({
    required GetCurrentCustomerProfileUseCase getCurrentCustomerProfileUseCase,
    required CompleteCustomerRegistrationUseCase
        completeCustomerRegistrationUseCase,
  })  : _getCurrentCustomerProfileUseCase = getCurrentCustomerProfileUseCase,
        _completeCustomerRegistrationUseCase =
            completeCustomerRegistrationUseCase;

  Future<CustomerProfile?> getCurrentCustomerProfile() {
    return _getCurrentCustomerProfileUseCase();
  }

  Future<void> completeCustomerRegistration({
    required String fullName,
    required String countryCode,
    required String currency,
    required String pin,
  }) {
    return _completeCustomerRegistrationUseCase(
      fullName: fullName,
      countryCode: countryCode,
      currency: currency,
      pin: pin,
    );
  }
}
