import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/admin/domain/repositories/admin_repository.dart';
import 'package:sebgo_pay/features/admin/domain/usecases/check_admin_access_usecase.dart';

class MockAdminRepository extends Mock implements AdminRepository {}

void main() {
  late MockAdminRepository repository;
  late CheckAdminAccessUseCase useCase;

  setUp(() {
    repository = MockAdminRepository();
    useCase = CheckAdminAccessUseCase(repository);
  });

  group('CheckAdminAccessUseCase', () {
    test('autorise un utilisateur administrateur', () async {
      when(() => repository.isCurrentUserAdmin()).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, isTrue);
      verify(() => repository.isCurrentUserAdmin()).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('refuse un utilisateur non administrateur', () async {
      when(() => repository.isCurrentUserAdmin())
          .thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, isFalse);
      verify(() => repository.isCurrentUserAdmin()).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('propage une erreur du repository', () async {
      final failure = Exception('Erreur de verification admin');

      when(() => repository.isCurrentUserAdmin()).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(useCase(), throwsA(same(failure)));

      verify(() => repository.isCurrentUserAdmin()).called(1);
      verifyNoMoreInteractions(repository);
    });
  });
}
