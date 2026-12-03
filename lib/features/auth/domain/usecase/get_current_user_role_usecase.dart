import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';

class GetCurrentUserRoleUseCase {
  final AuthSessionRepository repository;

  GetCurrentUserRoleUseCase(this.repository);

  Future<String?> call() {
    return repository.getCurrentUserRole();
  }
}
