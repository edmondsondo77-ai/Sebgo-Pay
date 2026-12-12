import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';

import 'package:sebgo_pay/features/auth/data/datasources/merchant_onboarding_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/data/repositories/merchant_onboarding_repository_impl.dart';

class FakeMerchantOnboardingRemoteDataSource
    implements MerchantOnboardingRemoteDataSource {
  bool onboardingComplete = false;

  String? businessNameReceived;
  String? businessTypeReceived;
  String? registrationNumberReceived;
  String? businessDescriptionReceived;
  Object? errorToThrow;
  MerchantOnboardingRequest? request;

  @override
  Future<bool> isMerchantOnboardingComplete() async {
    return onboardingComplete;
  }

  @override
  Future<String> completeMerchantOnboarding({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;

    businessNameReceived = businessName;
    businessTypeReceived = businessType;
    registrationNumberReceived = registrationNumber;
    businessDescriptionReceived = businessDescription;

    return 'request-id-123';
  }

  @override
  Future<MerchantOnboardingRequest?> getMyMerchantOnboardingRequest() async {
    if (errorToThrow != null) throw errorToThrow!;
    return request;
  }
}

void main() {
  late FakeMerchantOnboardingRemoteDataSource dataSource;
  late MerchantOnboardingRepositoryImpl repository;

  setUp(() {
    dataSource = FakeMerchantOnboardingRemoteDataSource();
    repository = MerchantOnboardingRepositoryImpl(dataSource);
  });

  test('transmet la vÃ©rification du statut onboarding', () async {
    expect(await repository.isMerchantOnboardingComplete(), false);

    dataSource.onboardingComplete = true;

    expect(await repository.isMerchantOnboardingComplete(), true);
  });

  test('transmet les informations obligatoires de la demande', () async {
    final result = await repository.completeMerchantOnboarding(
      businessName: 'Commerce Test',
      businessType: 'RETAIL',
    );

    expect(result, 'request-id-123');
    expect(dataSource.businessNameReceived, 'Commerce Test');
    expect(dataSource.businessTypeReceived, 'RETAIL');
    expect(dataSource.registrationNumberReceived, isNull);
    expect(dataSource.businessDescriptionReceived, isNull);
  });

  test('propage une erreur de onboarding marchand', () async {
    final expectedError = StateError('Erreur onboarding');
    dataSource.errorToThrow = expectedError;

    await expectLater(
      repository.completeMerchantOnboarding(
        businessName: 'Commerce Test',
        businessType: 'RETAIL',
      ),
      throwsA(same(expectedError)),
    );
  });

  test('transmet Ã©galement les informations facultatives', () async {
    await repository.completeMerchantOnboarding(
      businessName: 'Commerce Test',
      businessType: 'RETAIL',
      registrationNumber: 'BF123456',
      businessDescription: 'Commerce de produits divers',
    );

    expect(dataSource.registrationNumberReceived, 'BF123456');
    expect(
      dataSource.businessDescriptionReceived,
      'Commerce de produits divers',
    );
  });
}
