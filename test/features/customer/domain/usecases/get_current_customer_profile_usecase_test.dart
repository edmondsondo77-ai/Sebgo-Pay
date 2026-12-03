import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/customer/domain/entities/customer_profile.dart';
import 'package:sebgo_pay/features/customer/domain/repositories/customer_repository.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/get_current_customer_profile_usecase.dart';

class MockCustomerRepository extends Mock implements CustomerRepository {}

void main() {
  late MockCustomerRepository repository;
  late GetCurrentCustomerProfileUseCase useCase;

  setUp(() {
    repository = MockCustomerRepository();
    useCase = GetCurrentCustomerProfileUseCase(repository);
  });

  group('GetCurrentCustomerProfileUseCase', () {
    test('retourne le profil du client', () async {
      const profile = CustomerProfile(
        fullName: 'Edmond Sondo',
        countryCode: 'BF',
        currency: 'XOF',
      );

      when(
        () => repository.getCurrentCustomerProfile(),
      ).thenAnswer((_) async => profile);

      final result = await useCase();

      expect(result, same(profile));
      expect(result!.fullName, 'Edmond Sondo');
      expect(result.countryCode, 'BF');
      expect(result.currency, 'XOF');

      verify(() => repository.getCurrentCustomerProfile()).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('retourne null lorsqu aucun profil existe', () async {
      when(
        () => repository.getCurrentCustomerProfile(),
      ).thenAnswer((_) async => null);

      final result = await useCase();

      expect(result, isNull);

      verify(() => repository.getCurrentCustomerProfile()).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('propage les erreurs du repository', () async {
      final failure = Exception('Erreur de récupération du profil');

      when(
        () => repository.getCurrentCustomerProfile(),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(useCase(), throwsA(same(failure)));

      verify(() => repository.getCurrentCustomerProfile()).called(1);
      verifyNoMoreInteractions(repository);
    });
  });
}
