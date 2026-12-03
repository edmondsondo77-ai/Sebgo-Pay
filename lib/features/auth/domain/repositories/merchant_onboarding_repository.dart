abstract class MerchantOnboardingRepository {
  Future<bool> isMerchantOnboardingComplete();

  Future<String> completeMerchantOnboarding({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  });
}
