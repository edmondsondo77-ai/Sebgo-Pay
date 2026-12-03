import 'package:sebgo_pay/features/customer/domain/entities/customer_profile.dart';
import 'package:sebgo_pay/features/customer/domain/repositories/customer_repository.dart';

/// Récupère le profil du client actuellement authentifié.
class GetCurrentCustomerProfileUseCase {
  final CustomerRepository _repository;

  const GetCurrentCustomerProfileUseCase(this._repository);

  Future<CustomerProfile?> call() {
    return _repository.getCurrentCustomerProfile();
  }
}
