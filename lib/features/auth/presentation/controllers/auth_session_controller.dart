import 'package:sebgo_pay/features/auth/domain/usecase/check_active_session_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_current_user_role_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/has_account_pin_configured_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/send_otp_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/sign_out_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/verify_otp_usecase.dart';

/// Centralise les opérations communes d'authentification.
///
/// Ce contrôleur ne gère ni l'inscription client,
/// ni l'onboarding marchand, ni la vérification du PIN.
class AuthSessionController {
  final SendOtpUseCase _sendOtpUseCase;
  final VerifyOtpUseCase _verifyOtpUseCase;
  final CheckActiveSessionUseCase _checkActiveSessionUseCase;
  final GetCurrentUserRoleUseCase _getCurrentUserRoleUseCase;
  final HasAccountPinConfiguredUseCase _hasAccountPinConfiguredUseCase;
  final SignOutUseCase _signOutUseCase;

  AuthSessionController({
    required SendOtpUseCase sendOtpUseCase,
    required VerifyOtpUseCase verifyOtpUseCase,
    required CheckActiveSessionUseCase checkActiveSessionUseCase,
    required GetCurrentUserRoleUseCase getCurrentUserRoleUseCase,
    required HasAccountPinConfiguredUseCase hasAccountPinConfiguredUseCase,
    required SignOutUseCase signOutUseCase,
  })  : _sendOtpUseCase = sendOtpUseCase,
        _verifyOtpUseCase = verifyOtpUseCase,
        _checkActiveSessionUseCase = checkActiveSessionUseCase,
        _getCurrentUserRoleUseCase = getCurrentUserRoleUseCase,
        _hasAccountPinConfiguredUseCase = hasAccountPinConfiguredUseCase,
        _signOutUseCase = signOutUseCase;

  Future<void> sendOtp({
    required String phone,
    required bool shouldCreateUser,
  }) {
    return _sendOtpUseCase(
      phone: phone,
      shouldCreateUser: shouldCreateUser,
    );
  }

  Future<bool> verifyOtp({
    required String phone,
    required String token,
  }) {
    return _verifyOtpUseCase(
      phone: phone,
      token: token,
    );
  }

  Future<bool> hasActiveSession() {
    return _checkActiveSessionUseCase();
  }

  Future<String?> getCurrentUserRole() {
    return _getCurrentUserRoleUseCase();
  }

  Future<bool> hasAccountPinConfigured() {
    return _hasAccountPinConfiguredUseCase();
  }

  Future<void> signOut() {
    return _signOutUseCase();
  }
}
