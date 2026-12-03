import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';

class SignOutUseCase {
  final AuthSessionRepository repository;

  SignOutUseCase(this.repository);

  Future<void> call() {
    return repository.signOut();
  }
}
