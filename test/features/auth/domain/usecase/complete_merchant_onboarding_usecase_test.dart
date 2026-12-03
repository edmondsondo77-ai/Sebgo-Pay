import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/repositories/merchant_onboarding_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/complete_merchant_onboarding_usecase.dart';

class MockMerchantOnboardingRepository extends Mock
    implements MerchantOnboardingRepository {}

void main() {
  late MockMerchantOnboardingRepository repository;
  late CompleteMerchantOnboardingUseCase useCase;

  setUp(() {
    repository = MockMerchantOnboardingRepository();
    useCase = CompleteMerchantOnboardingUseCase(repository);
  });

  group('CompleteMerchantOnboardingUseCase', () {
    const businessName = 'Commerce de test';
    const businessType = 'Commerce général';
    const registrationNumber = 'RC-2026-001';
    const businessDescription = 'Vente de produits divers';

    test('transmet les informations complètes de la demande', () async {
      const applicationId = 'application-id-test';

      when(
        () => repository.completeMerchantOnboarding(
          businessName: businessName,
          businessType: businessType,
          registrationNumber: registrationNumber,
          businessDescription: businessDescription,
        ),
      ).thenAnswer((_) async => applicationId);

      final result = await useCase(
        businessName: businessName,
        businessType: businessType,
        registrationNumber: registrationNumber,
        businessDescription: businessDescription,
      );

      expect(result, applicationId);

      verify(
        () => repository.completeMerchantOnboarding(
          businessName: businessName,
          businessType: businessType,
          registrationNumber: registrationNumber,
          businessDescription: businessDescription,
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('accepte les champs facultatifs absents', () async {
      const applicationId = 'application-id-minimal';

      when(
        () => repository.completeMerchantOnboarding(
          businessName: 'Boutique',
          businessType: 'Commerce',
        ),
      ).thenAnswer((_) async => applicationId);

      final result = await useCase(
        businessName: 'Boutique',
        businessType: 'Commerce',
      );

      expect(result, applicationId);

      verify(
        () => repository.completeMerchantOnboarding(
          businessName: 'Boutique',
          businessType: 'Commerce',
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('ne demande pas de PIN lors de la demande marchand', () async {
      const applicationId = 'application-id-without-pin';

      when(
        () => repository.completeMerchantOnboarding(
          businessName: businessName,
          businessType: businessType,
        ),
      ).thenAnswer((_) async => applicationId);

      final result = await useCase(
        businessName: businessName,
        businessType: businessType,
      );

      expect(result, applicationId);

      verify(
        () => repository.completeMerchantOnboarding(
          businessName: businessName,
          businessType: businessType,
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage les erreurs du repository', () async {
      final failure = Exception(
        'Merchant onboarding submission failed',
      );

      when(
        () => repository.completeMerchantOnboarding(
          businessName: businessName,
          businessType: businessType,
          registrationNumber: registrationNumber,
          businessDescription: businessDescription,
        ),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(
          businessName: businessName,
          businessType: businessType,
          registrationNumber: registrationNumber,
          businessDescription: businessDescription,
        ),
        throwsA(same(failure)),
      );

      verify(
        () => repository.completeMerchantOnboarding(
          businessName: businessName,
          businessType: businessType,
          registrationNumber: registrationNumber,
          businessDescription: businessDescription,
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
