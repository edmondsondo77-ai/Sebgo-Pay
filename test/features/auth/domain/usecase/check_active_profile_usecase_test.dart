import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_active_profile_usecase.dart';
import 'package:sebgo_pay/core/errors/app_exception.dart';

class MockAuthSessionRepository extends Mock implements AuthSessionRepository {}

void main() {
  late MockAuthSessionRepository repository;
  late CheckActiveProfileUseCase useCase;

  setUp(() {
    repository = MockAuthSessionRepository();
    useCase = CheckActiveProfileUseCase(repository);
  });

  group('CheckActiveProfileUseCase', () {
    test('retourne true lorsque le profil est actif', () async {
      when(
        () => repository.isCurrentUserActive(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, isTrue);

      verify(
        () => repository.isCurrentUserActive(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('retourne false lorsque le profil est inactif', () async {
      when(
        () => repository.isCurrentUserActive(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, isFalse);

      verify(
        () => repository.isCurrentUserActive(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage une AuthenticationException du repository', () async {
      const failure = AuthenticationException(
        'Impossible de vérifier le profil utilisateur.',
        code: 'AUTH_ERROR',
      );

      when(
        () => repository.isCurrentUserActive(),
      ).thenAnswer((_) async => throw failure);

      await expectLater(
        useCase(),
        throwsA(same(failure)),
      );

      verify(
        () => repository.isCurrentUserActive(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage une ServerException du repository', () async {
      const failure = ServerException(
        'Erreur serveur pendant la vérification du profil.',
        code: 'SERVER_ERROR',
      );

      when(
        () => repository.isCurrentUserActive(),
      ).thenAnswer((_) async => throw failure);

      await expectLater(
        useCase(),
        throwsA(same(failure)),
      );

      verify(
        () => repository.isCurrentUserActive(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('ne réalise aucune opération supplémentaire', () async {
      when(
        () => repository.isCurrentUserActive(),
      ).thenAnswer((_) async => true);

      await useCase();

      verify(
        () => repository.isCurrentUserActive(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
