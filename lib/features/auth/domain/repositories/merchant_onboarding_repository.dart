import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';

abstract class MerchantOnboardingRepository {
  Future<MerchantOnboardingRequest?> getMyMerchantOnboardingRequest();

  Future<bool> isMerchantOnboardingComplete();

  Future<String> completeMerchantOnboarding({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  });
}
