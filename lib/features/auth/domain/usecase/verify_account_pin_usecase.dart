import 'package:sebgo_pay/features/auth/domain/repositories/account_pin_repository.dart';

/// Vérifie le PIN personnel partagé du compte connecté.
///
/// Ce cas d'utilisation est indépendant du rôle (client ou marchand).
class VerifyAccountPinUseCase {
  final AccountPinRepository repository;

  const VerifyAccountPinUseCase(this.repository);

  Future<bool> call({required String pin}) {
    return repository.verifyAccountPin(pin: pin);
  }
}
