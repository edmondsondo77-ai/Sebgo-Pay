import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/customer/data/datasources/customer_remote_datasource.dart';
import 'package:sebgo_pay/features/customer/data/models/customer_profile_model.dart';
import 'package:sebgo_pay/features/customer/data/repositories/customer_repository_impl.dart';

class MockCustomerRemoteDataSource extends Mock
    implements CustomerRemoteDataSource {}

void main() {
  late MockCustomerRemoteDataSource remoteDataSource;
  late CustomerRepositoryImpl repository;

  setUp(() {
    remoteDataSource = MockCustomerRemoteDataSource();
    repository = CustomerRepositoryImpl(remoteDataSource);
  });

  group('CustomerRepositoryImpl - getCurrentCustomerProfile', () {
    test('délègue la récupération du profil au datasource', () async {
      const profile = CustomerProfileModel(
        fullName: 'Edmond Sondo',
        countryCode: 'BF',
        currency: 'XOF',
      );

      when(
        () => remoteDataSource.getCurrentCustomerProfile(),
      ).thenAnswer((_) async => profile);

      final result = await repository.getCurrentCustomerProfile();

      expect(result, same(profile));
      expect(result!.fullName, 'Edmond Sondo');
      expect(result.countryCode, 'BF');
      expect(result.currency, 'XOF');

      verify(
        () => remoteDataSource.getCurrentCustomerProfile(),
      ).called(1);

      verifyNoMoreInteractions(remoteDataSource);
    });

    test('retourne null lorsque le datasource ne trouve aucun profil',
        () async {
      when(
        () => remoteDataSource.getCurrentCustomerProfile(),
      ).thenAnswer((_) async => null);

      final result = await repository.getCurrentCustomerProfile();

      expect(result, isNull);

      verify(
        () => remoteDataSource.getCurrentCustomerProfile(),
      ).called(1);

      verifyNoMoreInteractions(remoteDataSource);
    });
  });

  group('CustomerRepositoryImpl - completeCustomerRegistration', () {
    test('transmet tous les paramètres au datasource', () async {
      when(
        () => remoteDataSource.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
      ).thenAnswer((_) async {});

      await repository.completeCustomerRegistration(
        fullName: 'Edmond Sondo',
        countryCode: 'BF',
        currency: 'XOF',
        pin: '1234',
      );

      verify(
        () => remoteDataSource.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
      ).called(1);

      verifyNoMoreInteractions(remoteDataSource);
    });

    test('propage les erreurs du datasource', () async {
      final failure = Exception('Erreur inscription');

      when(
        () => remoteDataSource.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        repository.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
        throwsA(same(failure)),
      );

      verify(
        () => remoteDataSource.completeCustomerRegistration(
          fullName: 'Edmond Sondo',
          countryCode: 'BF',
          currency: 'XOF',
          pin: '1234',
        ),
      ).called(1);
    });
  });
}
