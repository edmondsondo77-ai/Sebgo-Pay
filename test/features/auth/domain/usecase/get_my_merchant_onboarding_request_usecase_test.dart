import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/merchant_onboarding_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_my_merchant_onboarding_request_usecase.dart';

class MockMerchantOnboardingRepository extends Mock
    implements MerchantOnboardingRepository {}

void main() {
  late MockMerchantOnboardingRepository repository;
  late GetMyMerchantOnboardingRequestUseCase useCase;

  setUp(() {
    repository = MockMerchantOnboardingRepository();
    useCase = GetMyMerchantOnboardingRequestUseCase(repository);
  });

  test('retourne le dossier personnel', () async {
    final request = MerchantOnboardingRequest(
      requestId: 'request-001',
      businessName: 'Boutique',
      businessType: 'Commerce',
      requestStatus: 'PENDING',
      submittedAt: DateTime.utc(2026, 12, 11),
    );

    when(() => repository.getMyMerchantOnboardingRequest())
        .thenAnswer((_) async => request);

    expect(await useCase(), same(request));

    verify(() => repository.getMyMerchantOnboardingRequest()).called(1);
    verifyNoMoreInteractions(repository);
  });

  test('retourne null si aucun dossier existe', () async {
    when(() => repository.getMyMerchantOnboardingRequest())
        .thenAnswer((_) async => null);

    expect(await useCase(), isNull);

    verify(() => repository.getMyMerchantOnboardingRequest()).called(1);
    verifyNoMoreInteractions(repository);
  });

  test('propage les erreurs du repository', () async {
    final failure = Exception('Erreur de lecture');

    when(() => repository.getMyMerchantOnboardingRequest())
        .thenAnswer((_) async => throw failure);

    await expectLater(useCase(), throwsA(same(failure)));

    verify(() => repository.getMyMerchantOnboardingRequest()).called(1);
    verifyNoMoreInteractions(repository);
  });
}
