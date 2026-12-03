import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_active_session_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_current_user_role_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_onboarding_status_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_active_profile_usecase.dart';

/// Détermine si l'utilisateur connecté peut accéder à l'espace marchand.
class CheckMerchantAccessUseCase {
  final CheckActiveSessionUseCase checkActiveSessionUseCase;
  final GetCurrentUserRoleUseCase getCurrentUserRoleUseCase;
  final CheckOnboardingStatusUseCase checkOnboardingStatusUseCase;
  final CheckActiveProfileUseCase checkActiveProfileUseCase;

  CheckMerchantAccessUseCase({
    required this.checkActiveSessionUseCase,
    required this.getCurrentUserRoleUseCase,
    required this.checkOnboardingStatusUseCase,
    required this.checkActiveProfileUseCase,
  });

  Future<MerchantAccessState> call() async {
    try {
      // 1. Vérifier la session Supabase.
      final hasSession = await checkActiveSessionUseCase();

      if (!hasSession) {
        return MerchantAccessState.unauthenticated;
      }

      // 2. Vérifier l'existence du profil et récupérer son rôle.
      final role = await getCurrentUserRoleUseCase();

      if (role == null) {
        return MerchantAccessState.profileMissing;
      }

      // 3. Normaliser et vérifier le rôle marchand.
      final normalizedRole = role.trim().toLowerCase();

      if (normalizedRole.isEmpty) {
        return MerchantAccessState.profileMissing;
      }

      if (normalizedRole != 'merchant') {
        return MerchantAccessState.unauthorizedRole;
      }

      // 4. Vérifier que le compte n'est pas suspendu ou désactivé.
      final isActive = await checkActiveProfileUseCase();

      if (!isActive) {
        return MerchantAccessState.inactive;
      }

      // 5. Vérifier que l'inscription marchand est terminée.
      final onboardingComplete = await checkOnboardingStatusUseCase();

      if (!onboardingComplete) {
        return MerchantAccessState.onboardingIncomplete;
      }

      // 6. Le marchand peut passer à la vérification du PIN.
      return MerchantAccessState.authenticated;
    } catch (_) {
      return MerchantAccessState.error;
    }
  }
}
