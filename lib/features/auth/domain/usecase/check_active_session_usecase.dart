import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';

class CheckActiveSessionUseCase {
  final AuthSessionRepository repository;

  CheckActiveSessionUseCase(this.repository);

  Future<bool> call() {
    return repository.hasActiveSession();
  }
}
