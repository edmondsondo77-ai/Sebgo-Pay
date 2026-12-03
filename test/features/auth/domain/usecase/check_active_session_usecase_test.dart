import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_active_session_usecase.dart';

class MockAuthSessionRepository extends Mock implements AuthSessionRepository {}

void main() {
  late MockAuthSessionRepository repository;
  late CheckActiveSessionUseCase useCase;

  setUp(() {
    repository = MockAuthSessionRepository();
    useCase = CheckActiveSessionUseCase(repository);
  });

  group('CheckActiveSessionUseCase', () {
    test('retourne true lorsqu une session est active', () async {
      when(
        () => repository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, isTrue);

      verify(
        () => repository.hasActiveSession(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('retourne false lorsqu aucune session n est active', () async {
      when(
        () => repository.hasActiveSession(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, isFalse);

      verify(
        () => repository.hasActiveSession(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage une AuthenticationException du repository', () async {
      const failure = AuthenticationException(
        'Impossible de vérifier la session utilisateur.',
        code: 'AUTH_ERROR',
      );

      when(
        () => repository.hasActiveSession(),
      ).thenAnswer((_) async => throw failure);

      await expectLater(
        useCase(),
        throwsA(same(failure)),
      );

      verify(
        () => repository.hasActiveSession(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage une ServerException du repository', () async {
      const failure = ServerException(
        'Erreur serveur pendant la vérification de la session.',
        code: 'SERVER_ERROR',
      );

      when(
        () => repository.hasActiveSession(),
      ).thenAnswer((_) async => throw failure);

      await expectLater(
        useCase(),
        throwsA(same(failure)),
      );

      verify(
        () => repository.hasActiveSession(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('appelle le repository une seule fois', () async {
      when(
        () => repository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      await useCase();

      verify(
        () => repository.hasActiveSession(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
