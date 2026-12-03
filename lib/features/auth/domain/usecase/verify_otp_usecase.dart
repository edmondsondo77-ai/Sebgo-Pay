import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';

/// Vérifie le code OTP fourni par l'utilisateur.
class VerifyOtpUseCase {
  final AuthSessionRepository repository;

  VerifyOtpUseCase(this.repository);

  Future<bool> call({
    required String phone,
    required String token,
  }) {
    return repository.verifyOtp(
      phone: phone,
      token: token,
    );
  }
}
