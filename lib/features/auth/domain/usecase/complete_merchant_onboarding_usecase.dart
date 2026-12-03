import 'package:sebgo_pay/features/auth/domain/repositories/merchant_onboarding_repository.dart';

/// Soumet une demande de statut marchand pour un compte client.
/// Le PIN existant n'est ni demandÃƒÂ© ni modifiÃƒÂ©.
class CompleteMerchantOnboardingUseCase {
  final MerchantOnboardingRepository repository;

  const CompleteMerchantOnboardingUseCase(this.repository);

  Future<String> call({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) {
    return repository.completeMerchantOnboarding(
      businessName: businessName,
      businessType: businessType,
      registrationNumber: registrationNumber,
      businessDescription: businessDescription,
    );
  }
}
