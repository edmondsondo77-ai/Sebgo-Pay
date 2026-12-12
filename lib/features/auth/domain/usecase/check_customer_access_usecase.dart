import 'package:sebgo_pay/features/auth/domain/entities/customer_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/account_pin_repository.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';

/// Vérifie qu'un utilisateur peut accéder aux fonctionnalités client.
///
/// Les rôles customer et merchant peuvent utiliser l'espace client.
/// Le terminal marchand est contrôlé séparément.
class CheckCustomerAccessUseCase {
  final AuthSessionRepository sessionRepository;
  final AccountPinRepository accountPinRepository;

  CheckCustomerAccessUseCase(
    this.sessionRepository,
    this.accountPinRepository,
  );

  Future<CustomerAccessState> call() async {
    try {
      // 1. Vérifier la session.
      if (!await sessionRepository.hasActiveSession()) {
        return CustomerAccessState.unauthenticated;
      }

      // 2. Vérifier le rôle du compte.
      final role = await sessionRepository.getCurrentUserRole();

      if (role == null || role.trim().isEmpty) {
        return CustomerAccessState.profileMissing;
      }

      final normalizedRole = role.trim().toLowerCase();

      if (normalizedRole != 'customer' && normalizedRole != 'merchant') {
        return CustomerAccessState.unauthorizedRole;
      }

      // 3. Vérifier que le profil est actif.
      if (!await sessionRepository.isCurrentUserActive()) {
        return CustomerAccessState.inactive;
      }

      // 4. Vérifier que le PIN personnel est configuré.
      if (!await accountPinRepository.hasAccountPinConfigured()) {
        return CustomerAccessState.pinSetupRequired;
      }

      return normalizedRole == 'merchant'
          ? CustomerAccessState.merchantAuthenticated
          : CustomerAccessState.authenticated;
    } catch (_) {
      return CustomerAccessState.error;
    }
  }
}
