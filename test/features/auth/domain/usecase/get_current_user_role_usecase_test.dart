import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_current_user_role_usecase.dart';

class MockAuthSessionRepository extends Mock implements AuthSessionRepository {}

void main() {
  late MockAuthSessionRepository repository;
  late GetCurrentUserRoleUseCase useCase;

  setUp(() {
    repository = MockAuthSessionRepository();
    useCase = GetCurrentUserRoleUseCase(repository);
  });

  group('GetCurrentUserRoleUseCase', () {
    test('retourne merchant lorsque le rôle est merchant', () async {
      when(
        () => repository.getCurrentUserRole(),
      ).thenAnswer((_) async => 'merchant');

      final result = await useCase();

      expect(result, 'merchant');

      verify(
        () => repository.getCurrentUserRole(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('retourne customer lorsque le rôle est customer', () async {
      when(
        () => repository.getCurrentUserRole(),
      ).thenAnswer((_) async => 'customer');

      final result = await useCase();

      expect(result, 'customer');

      verify(
        () => repository.getCurrentUserRole(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('retourne null lorsque le profil ne possède aucun rôle', () async {
      when(
        () => repository.getCurrentUserRole(),
      ).thenAnswer((_) async => null);

      final result = await useCase();

      expect(result, isNull);

      verify(
        () => repository.getCurrentUserRole(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('transmet le rôle retourné sans le modifier', () async {
      const role = 'customer';

      when(
        () => repository.getCurrentUserRole(),
      ).thenAnswer((_) async => role);

      final result = await useCase();

      expect(result, same(role));

      verify(
        () => repository.getCurrentUserRole(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('ne normalise pas les espaces du rôle', () async {
      const role = ' MERCHANT ';

      when(
        () => repository.getCurrentUserRole(),
      ).thenAnswer((_) async => role);

      final result = await useCase();

      expect(result, role);
      expect(result, isNot('merchant'));

      verify(
        () => repository.getCurrentUserRole(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('ne modifie pas la casse du rôle', () async {
      const role = 'MERCHANT';

      when(
        () => repository.getCurrentUserRole(),
      ).thenAnswer((_) async => role);

      final result = await useCase();

      expect(result, role);
      expect(result, isNot('merchant'));

      verify(
        () => repository.getCurrentUserRole(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage les erreurs du repository', () async {
      final failure = Exception('Unable to retrieve user role');

      when(
        () => repository.getCurrentUserRole(),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(),
        throwsA(same(failure)),
      );

      verify(
        () => repository.getCurrentUserRole(),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
