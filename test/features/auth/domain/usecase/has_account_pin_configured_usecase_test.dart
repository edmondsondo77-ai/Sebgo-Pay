import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/repositories/account_pin_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/has_account_pin_configured_usecase.dart';

class MockAccountPinRepository extends Mock implements AccountPinRepository {}

void main() {
  late MockAccountPinRepository repository;
  late HasAccountPinConfiguredUseCase useCase;

  setUp(() {
    repository = MockAccountPinRepository();
    useCase = HasAccountPinConfiguredUseCase(repository);
  });

  group('HasAccountPinConfiguredUseCase', () {
    test('retourne true lorsque le compte possède un PIN', () async {
      when(
        () => repository.hasAccountPinConfigured(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, isTrue);

      verify(
        () => repository.hasAccountPinConfigured(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('retourne false lorsque le compte ne possède pas de PIN', () async {
      when(
        () => repository.hasAccountPinConfigured(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, isFalse);

      verify(
        () => repository.hasAccountPinConfigured(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage les erreurs du repository', () async {
      final failure = Exception('Unable to check account PIN');

      when(
        () => repository.hasAccountPinConfigured(),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(),
        throwsA(same(failure)),
      );

      verify(
        () => repository.hasAccountPinConfigured(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
