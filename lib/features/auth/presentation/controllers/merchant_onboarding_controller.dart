import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_onboarding_status_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/verify_account_pin_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/complete_merchant_onboarding_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_current_user_role_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/sign_out_usecase.dart';

/// Gère les opérations spécifiques à l'accès et à l'onboarding marchand.
///
/// L'authentification OTP et l'inscription client sont gérées
/// par AuthSessionController et CustomerController.
class MerchantOnboardingController {
  final CheckMerchantAccessUseCase _checkMerchantAccessUseCase;
  final CheckOnboardingStatusUseCase _checkOnboardingStatusUseCase;
  final VerifyAccountPinUseCase _verifyAccountPinUseCase;
  final CompleteMerchantOnboardingUseCase _completeMerchantOnboardingUseCase;
  final GetCurrentUserRoleUseCase _getCurrentUserRoleUseCase;
  final SignOutUseCase _signOutUseCase;

  MerchantOnboardingController({
    required CheckMerchantAccessUseCase checkMerchantAccessUseCase,
    required CheckOnboardingStatusUseCase checkOnboardingStatusUseCase,
    required VerifyAccountPinUseCase verifyAccountPinUseCase,
    required CompleteMerchantOnboardingUseCase
        completeMerchantOnboardingUseCase,
    required GetCurrentUserRoleUseCase getCurrentUserRoleUseCase,
    required SignOutUseCase signOutUseCase,
  })  : _checkMerchantAccessUseCase = checkMerchantAccessUseCase,
        _checkOnboardingStatusUseCase = checkOnboardingStatusUseCase,
        _verifyAccountPinUseCase = verifyAccountPinUseCase,
        _completeMerchantOnboardingUseCase = completeMerchantOnboardingUseCase,
        _getCurrentUserRoleUseCase = getCurrentUserRoleUseCase,
        _signOutUseCase = signOutUseCase;

  /// Revérifie l'autorisation complète avant l'ouverture du terminal.
  Future<MerchantAccessState> checkMerchantAccess() {
    return _checkMerchantAccessUseCase();
  }

  Future<bool> isMerchantOnboardingComplete() =>
      _checkOnboardingStatusUseCase();

  Future<String?> getCurrentUserRole() => _getCurrentUserRoleUseCase();

  Future<void> signOut() => _signOutUseCase();

  Future<bool> verifyAccountPin({required String pin}) =>
      _verifyAccountPinUseCase(pin: pin);

  Future<String> completeMerchantOnboarding({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) {
    return _completeMerchantOnboardingUseCase(
      businessName: businessName,
      businessType: businessType,
      registrationNumber: registrationNumber,
      businessDescription: businessDescription,
    );
  }
}
