import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/repositories/merchant_onboarding_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_onboarding_status_usecase.dart';

class MockMerchantOnboardingRepository extends Mock
    implements MerchantOnboardingRepository {}

void main() {
  late MockMerchantOnboardingRepository repository;
  late CheckOnboardingStatusUseCase useCase;

  setUp(() {
    repository = MockMerchantOnboardingRepository();
    useCase = CheckOnboardingStatusUseCase(repository);
  });

  group('CheckOnboardingStatusUseCase', () {
    test('retourne true lorsque onboarding marchand est terminé', () async {
      when(
        () => repository.isMerchantOnboardingComplete(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, isTrue);

      verify(
        () => repository.isMerchantOnboardingComplete(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('retourne false lorsque onboarding marchand est incomplet', () async {
      when(
        () => repository.isMerchantOnboardingComplete(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, isFalse);

      verify(
        () => repository.isMerchantOnboardingComplete(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage les erreurs du repository', () async {
      final failure = Exception('Onboarding verification failed');

      when(
        () => repository.isMerchantOnboardingComplete(),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(),
        throwsA(same(failure)),
      );

      verify(
        () => repository.isMerchantOnboardingComplete(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
