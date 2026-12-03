import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/repositories/account_pin_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/verify_account_pin_usecase.dart';

class MockAccountPinRepository extends Mock implements AccountPinRepository {}

void main() {
  late MockAccountPinRepository repository;
  late VerifyAccountPinUseCase useCase;

  setUp(() {
    repository = MockAccountPinRepository();
    useCase = VerifyAccountPinUseCase(repository);
  });

  group('VerifyAccountPinUseCase', () {
    test('retourne true lorsque le PIN est valide', () async {
      when(
        () => repository.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) async => true);

      final result = await useCase(pin: '1234');

      expect(result, isTrue);

      verify(
        () => repository.verifyAccountPin(pin: '1234'),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('retourne false lorsque le PIN est incorrect', () async {
      when(
        () => repository.verifyAccountPin(pin: '0000'),
      ).thenAnswer((_) async => false);

      final result = await useCase(pin: '0000');

      expect(result, isFalse);

      verify(
        () => repository.verifyAccountPin(pin: '0000'),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage les erreurs du repository', () async {
      final failure = Exception('Account PIN verification failed');

      when(
        () => repository.verifyAccountPin(pin: '1234'),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(pin: '1234'),
        throwsA(same(failure)),
      );

      verify(
        () => repository.verifyAccountPin(pin: '1234'),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
