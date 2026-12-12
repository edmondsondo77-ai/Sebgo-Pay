import 'package:sebgo_pay/features/auth/data/datasources/merchant_onboarding_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/merchant_onboarding_repository.dart';

/// Implémentation du contrat d'onboarding marchand.
class MerchantOnboardingRepositoryImpl implements MerchantOnboardingRepository {
  final MerchantOnboardingRemoteDataSource _remoteDataSource;

  MerchantOnboardingRepositoryImpl(this._remoteDataSource);

  @override
  Future<MerchantOnboardingRequest?> getMyMerchantOnboardingRequest() {
    return _remoteDataSource.getMyMerchantOnboardingRequest();
  }

  @override
  Future<bool> isMerchantOnboardingComplete() {
    return _remoteDataSource.isMerchantOnboardingComplete();
  }

  @override
  Future<String> completeMerchantOnboarding({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) {
    return _remoteDataSource.completeMerchantOnboarding(
      businessName: businessName,
      businessType: businessType,
      registrationNumber: registrationNumber,
      businessDescription: businessDescription,
    );
  }
}
