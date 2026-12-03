import 'package:sebgo_pay/features/auth/domain/repositories/account_pin_repository.dart';

/// Indique si le compte connecté possède déjà un PIN personnel configuré.
class HasAccountPinConfiguredUseCase {
  final AccountPinRepository repository;

  const HasAccountPinConfiguredUseCase(this.repository);

  Future<bool> call() => repository.hasAccountPinConfigured();
}
