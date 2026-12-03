import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/customer/domain/entities/customer_profile.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/complete_customer_registration_usecase.dart';
import 'package:sebgo_pay/features/customer/domain/usecases/get_current_customer_profile_usecase.dart';
import 'package:sebgo_pay/features/customer/presentation/controllers/customer_controller.dart';

class MockGetCurrentCustomerProfileUseCase extends Mock
    implements GetCurrentCustomerProfileUseCase {}

class MockCompleteCustomerRegistrationUseCase extends Mock
    implements CompleteCustomerRegistrationUseCase {}

void main() {
  late MockGetCurrentCustomerProfileUseCase getCurrentCustomerProfile;
  late MockCompleteCustomerRegistrationUseCase completeRegistration;
  late CustomerController controller;

  const fullName = 'Awa Traore';
  const countryCode = 'BF';
  const currency = 'XOF';
  const pin = '4826';

  setUp(() {
    getCurrentCustomerProfile = MockGetCurrentCustomerProfileUseCase();
    completeRegistration = MockCompleteCustomerRegistrationUseCase();

    controller = CustomerController(
      getCurrentCustomerProfileUseCase: getCurrentCustomerProfile,
      completeCustomerRegistrationUseCase: completeRegistration,
    );
  });

  group('CustomerController', () {
    group('getCurrentCustomerProfile', () {
      test('recupere le profil du client connecte', () async {
        const profile = CustomerProfile(
          fullName: fullName,
          countryCode: countryCode,
          currency: currency,
        );

        when(
          () => getCurrentCustomerProfile(),
        ).thenAnswer((_) async => profile);

        final result = await controller.getCurrentCustomerProfile();

        expect(result, same(profile));
        expect(result!.fullName, fullName);
        expect(result.countryCode, countryCode);
        expect(result.currency, currency);

        verify(() => getCurrentCustomerProfile()).called(1);
        verifyNoMoreInteractions(getCurrentCustomerProfile);
      });

      test('retourne null lorsque le profil est absent', () async {
        when(
          () => getCurrentCustomerProfile(),
        ).thenAnswer((_) async => null);

        final result = await controller.getCurrentCustomerProfile();

        expect(result, isNull);

        verify(() => getCurrentCustomerProfile()).called(1);
        verifyNoMoreInteractions(getCurrentCustomerProfile);
      });

      test('propage les erreurs de recuperation du profil', () async {
        final failure = Exception('Erreur de recuperation du profil');

        when(
          () => getCurrentCustomerProfile(),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.getCurrentCustomerProfile(),
          throwsA(same(failure)),
        );

        verify(() => getCurrentCustomerProfile()).called(1);
        verifyNoMoreInteractions(getCurrentCustomerProfile);
      });
    });

    group('completeCustomerRegistration', () {
      test('transmet toutes les donnees de creation du compte client',
          () async {
        when(
          () => completeRegistration(
            fullName: fullName,
            countryCode: countryCode,
            currency: currency,
            pin: pin,
          ),
        ).thenAnswer((_) async {});

        await controller.completeCustomerRegistration(
          fullName: fullName,
          countryCode: countryCode,
          currency: currency,
          pin: pin,
        );

        verify(
          () => completeRegistration(
            fullName: fullName,
            countryCode: countryCode,
            currency: currency,
            pin: pin,
          ),
        ).called(1);

        verifyNoMoreInteractions(completeRegistration);
      });

      test('propage les erreurs de finalisation de inscription', () async {
        final failure = Exception('Erreur inscription');

        when(
          () => completeRegistration(
            fullName: fullName,
            countryCode: countryCode,
            currency: currency,
            pin: pin,
          ),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.completeCustomerRegistration(
            fullName: fullName,
            countryCode: countryCode,
            currency: currency,
            pin: pin,
          ),
          throwsA(same(failure)),
        );

        verify(
          () => completeRegistration(
            fullName: fullName,
            countryCode: countryCode,
            currency: currency,
            pin: pin,
          ),
        ).called(1);

        verifyNoMoreInteractions(completeRegistration);
      });
    });
  });
}
