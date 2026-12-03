import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/customer/domain/repositories/customer_repository.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/complete_customer_registration_usecase.dart';

class MockCustomerRepository extends Mock implements CustomerRepository {}

void main() {
  late MockCustomerRepository repository;
  late CompleteCustomerRegistrationUseCase useCase;

  setUp(() {
    repository = MockCustomerRepository();
    useCase = CompleteCustomerRegistrationUseCase(repository);
  });

  group('CompleteCustomerRegistrationUseCase', () {
    test('transmet toutes les informations au repository', () async {
      when(
        () => repository.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
      ).thenAnswer((_) async {});

      await useCase(
        fullName: 'Edmond Sondo',
        countryCode: 'BF',
        currency: 'XOF',
        pin: '1234',
      );

      verify(
        () => repository.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage les erreurs du repository', () async {
      final failure = Exception('Erreur lors de l inscription');

      when(
        () => repository.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
        throwsA(same(failure)),
      );

      verify(
        () => repository.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
      ).called(1);
    });
  });
}
