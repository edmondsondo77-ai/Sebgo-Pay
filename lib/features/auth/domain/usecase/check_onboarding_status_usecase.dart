import 'package:sebgo_pay/features/auth/domain/repositories/merchant_onboarding_repository.dart';

class CheckOnboardingStatusUseCase {
  final MerchantOnboardingRepository repository;

  CheckOnboardingStatusUseCase(this.repository);

  Future<bool> call() {
    return repository.isMerchantOnboardingComplete();
  }
}
