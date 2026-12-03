import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';

/// VÃƒÂ©rifie que le profil du compte connectÃƒÂ© est actif cÃƒÂ´tÃƒÂ© Supabase.
class CheckActiveProfileUseCase {
  final AuthSessionRepository repository;

  const CheckActiveProfileUseCase(this.repository);

  Future<bool> call() {
    return repository.isCurrentUserActive();
  }
}
