import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/data/datasources/merchant_onboarding_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/data/repositories/merchant_onboarding_repository_impl.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';

class MockMerchantOnboardingRemoteDataSource extends Mock
    implements MerchantOnboardingRemoteDataSource {}

void main() {
  late MockMerchantOnboardingRemoteDataSource dataSource;
  late MerchantOnboardingRepositoryImpl repository;

  setUp(() {
    dataSource = MockMerchantOnboardingRemoteDataSource();
    repository = MerchantOnboardingRepositoryImpl(dataSource);
  });

  test('transmet le dossier personnel du DataSource', () async {
    final request = MerchantOnboardingRequest(
      requestId: 'request-001',
      businessName: 'Boutique',
      businessType: 'Commerce',
      requestStatus: 'PENDING',
      submittedAt: DateTime.utc(2026, 12, 11),
    );

    when(() => dataSource.getMyMerchantOnboardingRequest())
        .thenAnswer((_) async => request);

    expect(await repository.getMyMerchantOnboardingRequest(), same(request));

    verify(() => dataSource.getMyMerchantOnboardingRequest()).called(1);
    verifyNoMoreInteractions(dataSource);
  });

  test('transmet null si aucun dossier existe', () async {
    when(() => dataSource.getMyMerchantOnboardingRequest())
        .thenAnswer((_) async => null);

    expect(await repository.getMyMerchantOnboardingRequest(), isNull);

    verify(() => dataSource.getMyMerchantOnboardingRequest()).called(1);
    verifyNoMoreInteractions(dataSource);
  });
}
