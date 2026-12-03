import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/sign_out_usecase.dart';

class MockAuthSessionRepository extends Mock implements AuthSessionRepository {}

void main() {
  late MockAuthSessionRepository repository;
  late SignOutUseCase useCase;

  setUp(() {
    repository = MockAuthSessionRepository();
    useCase = SignOutUseCase(repository);
  });

  group('SignOutUseCase', () {
    test('effectue la déconnexion via le repository', () async {
      when(
        () => repository.signOut(),
      ).thenAnswer((_) async {});

      await expectLater(
        useCase(),
        completes,
      );

      verify(
        () => repository.signOut(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage une exception du repository', () async {
      final failure = Exception('Sign out failed');

      when(
        () => repository.signOut(),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(),
        throwsA(same(failure)),
      );

      verify(
        () => repository.signOut(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
