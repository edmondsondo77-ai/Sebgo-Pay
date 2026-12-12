import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/merchant_onboarding_repository.dart';

class GetMyMerchantOnboardingRequestUseCase {
  final MerchantOnboardingRepository repository;

  GetMyMerchantOnboardingRequestUseCase(this.repository);

  Future<MerchantOnboardingRequest?> call() {
    return repository.getMyMerchantOnboardingRequest();
  }
}
