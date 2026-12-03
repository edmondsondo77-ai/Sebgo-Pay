import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';

class SendOtpUseCase {
  final AuthSessionRepository repository;

  SendOtpUseCase(this.repository);

  Future<void> call({
    required String phone,
    required bool shouldCreateUser,
  }) {
    return repository.sendOtp(
      phone: phone,
      shouldCreateUser: shouldCreateUser,
    );
  }
}
