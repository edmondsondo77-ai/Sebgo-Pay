import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/usecase/check_onboarding_status_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_my_merchant_onboarding_request_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/entities/merchant_onboarding_request.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/complete_merchant_onboarding_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_current_user_role_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/sign_out_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/verify_account_pin_usecase.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/merchant_onboarding_controller.dart';

import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';

class MockCheckOnboardingStatusUseCase extends Mock
    implements CheckOnboardingStatusUseCase {}

class MockGetMyMerchantOnboardingRequestUseCase extends Mock
    implements GetMyMerchantOnboardingRequestUseCase {}

class MockVerifyAccountPinUseCase extends Mock
    implements VerifyAccountPinUseCase {}

class MockCompleteMerchantOnboardingUseCase extends Mock
    implements CompleteMerchantOnboardingUseCase {}

class MockGetCurrentUserRoleUseCase extends Mock
    implements GetCurrentUserRoleUseCase {}

class MockSignOutUseCase extends Mock implements SignOutUseCase {}

class MockCheckMerchantAccessUseCase extends Mock
    implements CheckMerchantAccessUseCase {}

void main() {
  late MockCheckOnboardingStatusUseCase checkOnboarding;
  late MockGetMyMerchantOnboardingRequestUseCase getMyRequest;
  late MockVerifyAccountPinUseCase verifyPin;
  late MockCompleteMerchantOnboardingUseCase completeOnboarding;
  late MockGetCurrentUserRoleUseCase getCurrentUserRole;
  late MockSignOutUseCase signOut;
  late MerchantOnboardingController controller;
  late MockCheckMerchantAccessUseCase checkMerchantAccess;

  setUp(() {
    checkOnboarding = MockCheckOnboardingStatusUseCase();
    getMyRequest = MockGetMyMerchantOnboardingRequestUseCase();
    verifyPin = MockVerifyAccountPinUseCase();
    completeOnboarding = MockCompleteMerchantOnboardingUseCase();
    getCurrentUserRole = MockGetCurrentUserRoleUseCase();
    signOut = MockSignOutUseCase();
    checkMerchantAccess = MockCheckMerchantAccessUseCase();

    controller = MerchantOnboardingController(
      checkOnboardingStatusUseCase: checkOnboarding,
      getMyMerchantOnboardingRequestUseCase: getMyRequest,
      verifyAccountPinUseCase: verifyPin,
      completeMerchantOnboardingUseCase: completeOnboarding,
      getCurrentUserRoleUseCase: getCurrentUserRole,
      signOutUseCase: signOut,
      checkMerchantAccessUseCase: checkMerchantAccess,
    );
  });

  group('MerchantOnboardingController', () {
    test('retourne le dossier personnel de l’utilisateur connecté', () async {
      final request = MerchantOnboardingRequest(
        requestId: 'request-001',
        businessName: 'Boutique',
        businessType: 'Commerce',
        requestStatus: 'PENDING',
        submittedAt: DateTime.utc(2026, 12, 11),
      );

      when(() => getMyRequest()).thenAnswer((_) async => request);

      final result = await controller.getMyMerchantOnboardingRequest();

      expect(result, same(request));

      verify(() => getMyRequest()).called(1);
      verifyNoMoreInteractions(getMyRequest);
    });

    test('retourne null si aucun dossier personnel existe', () async {
      when(() => getMyRequest()).thenAnswer((_) async => null);

      expect(await controller.getMyMerchantOnboardingRequest(), isNull);

      verify(() => getMyRequest()).called(1);
      verifyNoMoreInteractions(getMyRequest);
    });
    group('checkMerchantAccess', () {
      test('retourne authenticated lorsque le compte est autorisÃ©', () async {
        when(
          () => checkMerchantAccess(),
        ).thenAnswer((_) async => MerchantAccessState.authenticated);

        final result = await controller.checkMerchantAccess();

        expect(result, MerchantAccessState.authenticated);

        verify(() => checkMerchantAccess()).called(1);
        verifyNoMoreInteractions(checkMerchantAccess);
      });

      test('retourne inactive lorsque le compte est dÃ©sactivÃ©', () async {
        when(
          () => checkMerchantAccess(),
        ).thenAnswer((_) async => MerchantAccessState.inactive);

        final result = await controller.checkMerchantAccess();

        expect(result, MerchantAccessState.inactive);

        verify(() => checkMerchantAccess()).called(1);
        verifyNoMoreInteractions(checkMerchantAccess);
      });

      test('propage les erreurs du contrÃ´le dâ€™accÃ¨s', () async {
        final failure = Exception('Erreur de contrÃ´le dâ€™accÃ¨s');

        when(
          () => checkMerchantAccess(),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.checkMerchantAccess(),
          throwsA(same(failure)),
        );

        verify(() => checkMerchantAccess()).called(1);
        verifyNoMoreInteractions(checkMerchantAccess);
      });
    });
    group('isMerchantOnboardingComplete', () {
      test('retourne true lorsque l onboarding est approuvÃ©', () async {
        when(
          () => checkOnboarding(),
        ).thenAnswer((_) async => true);

        final result = await controller.isMerchantOnboardingComplete();

        expect(result, isTrue);

        verify(() => checkOnboarding()).called(1);
        verifyNoMoreInteractions(checkOnboarding);
      });

      test('retourne false lorsque l onboarding est incomplet ou en attente',
          () async {
        when(
          () => checkOnboarding(),
        ).thenAnswer((_) async => false);

        final result = await controller.isMerchantOnboardingComplete();

        expect(result, isFalse);

        verify(() => checkOnboarding()).called(1);
        verifyNoMoreInteractions(checkOnboarding);
      });

      test('propage les erreurs du Use Case', () async {
        final failure = Exception('Erreur de vÃ©rification onboarding');

        when(
          () => checkOnboarding(),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.isMerchantOnboardingComplete(),
          throwsA(same(failure)),
        );

        verify(() => checkOnboarding()).called(1);
        verifyNoMoreInteractions(checkOnboarding);
      });
    });

    group('getCurrentUserRole', () {
      test('retourne merchant lorsque le rÃ´le est marchand', () async {
        when(
          () => getCurrentUserRole(),
        ).thenAnswer((_) async => 'merchant');

        final result = await controller.getCurrentUserRole();

        expect(result, 'merchant');

        verify(() => getCurrentUserRole()).called(1);
        verifyNoMoreInteractions(getCurrentUserRole);
      });

      test('retourne null lorsque le rÃ´le est absent', () async {
        when(
          () => getCurrentUserRole(),
        ).thenAnswer((_) async => null);

        final result = await controller.getCurrentUserRole();

        expect(result, isNull);

        verify(() => getCurrentUserRole()).called(1);
        verifyNoMoreInteractions(getCurrentUserRole);
      });

      test('propage les erreurs de rÃ©cupÃ©ration du rÃ´le', () async {
        final failure = Exception('Erreur de rÃ©cupÃ©ration du rÃ´le');

        when(
          () => getCurrentUserRole(),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.getCurrentUserRole(),
          throwsA(same(failure)),
        );

        verify(() => getCurrentUserRole()).called(1);
        verifyNoMoreInteractions(getCurrentUserRole);
      });
    });

    group('verifyAccountPin', () {
      test('retourne true lorsque le PIN est valide', () async {
        when(
          () => verifyPin(pin: '4826'),
        ).thenAnswer((_) async => true);

        final result = await controller.verifyAccountPin(pin: '4826');

        expect(result, isTrue);

        verify(() => verifyPin(pin: '4826')).called(1);
        verifyNoMoreInteractions(verifyPin);
      });

      test('retourne false lorsque le PIN est refusÃ©', () async {
        when(
          () => verifyPin(pin: '0000'),
        ).thenAnswer((_) async => false);

        final result = await controller.verifyAccountPin(pin: '0000');

        expect(result, isFalse);

        verify(() => verifyPin(pin: '0000')).called(1);
        verifyNoMoreInteractions(verifyPin);
      });

      test('propage les erreurs de vÃ©rification du PIN', () async {
        final failure = Exception('Erreur de vÃ©rification PIN');

        when(
          () => verifyPin(pin: '4826'),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.verifyAccountPin(pin: '4826'),
          throwsA(same(failure)),
        );

        verify(() => verifyPin(pin: '4826')).called(1);
        verifyNoMoreInteractions(verifyPin);
      });
    });

    group('completeMerchantOnboarding', () {
      test('transmet toutes les informations de la demande marchand', () async {
        when(
          () => completeOnboarding(
            businessName: 'Boutique Awa',
            businessType: 'Commerce',
            registrationNumber: 'RCCM-123',
            businessDescription: 'Vente de produits',
          ),
        ).thenAnswer((_) async => 'request-123');

        final result = await controller.completeMerchantOnboarding(
          businessName: 'Boutique Awa',
          businessType: 'Commerce',
          registrationNumber: 'RCCM-123',
          businessDescription: 'Vente de produits',
        );

        expect(result, 'request-123');

        verify(
          () => completeOnboarding(
            businessName: 'Boutique Awa',
            businessType: 'Commerce',
            registrationNumber: 'RCCM-123',
            businessDescription: 'Vente de produits',
          ),
        ).called(1);

        verifyNoMoreInteractions(completeOnboarding);
      });

      test('transmet null pour les champs facultatifs absents', () async {
        when(
          () => completeOnboarding(
            businessName: 'Atelier',
            businessType: 'Artisanat',
            registrationNumber: null,
            businessDescription: null,
          ),
        ).thenAnswer((_) async => 'request-456');

        final result = await controller.completeMerchantOnboarding(
          businessName: 'Atelier',
          businessType: 'Artisanat',
        );

        expect(result, 'request-456');

        verify(
          () => completeOnboarding(
            businessName: 'Atelier',
            businessType: 'Artisanat',
            registrationNumber: null,
            businessDescription: null,
          ),
        ).called(1);

        verifyNoMoreInteractions(completeOnboarding);
      });

      test('retourne l identifiant de demande sans modifier le rÃ´le',
          () async {
        when(
          () => completeOnboarding(
            businessName: 'Boutique Awa',
            businessType: 'Commerce',
            registrationNumber: null,
            businessDescription: null,
          ),
        ).thenAnswer((_) async => 'request-pending');

        when(
          () => getCurrentUserRole(),
        ).thenAnswer((_) async => 'customer');

        final requestId = await controller.completeMerchantOnboarding(
          businessName: 'Boutique Awa',
          businessType: 'Commerce',
        );

        final role = await controller.getCurrentUserRole();

        expect(requestId, 'request-pending');
        expect(role, 'customer');

        verify(
          () => completeOnboarding(
            businessName: 'Boutique Awa',
            businessType: 'Commerce',
            registrationNumber: null,
            businessDescription: null,
          ),
        ).called(1);

        verify(() => getCurrentUserRole()).called(1);

        verifyNoMoreInteractions(completeOnboarding);
        verifyNoMoreInteractions(getCurrentUserRole);
      });

      test('propage les erreurs de soumission de la demande', () async {
        final failure = Exception('Erreur de soumission');

        when(
          () => completeOnboarding(
            businessName: 'Boutique Awa',
            businessType: 'Commerce',
            registrationNumber: null,
            businessDescription: null,
          ),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.completeMerchantOnboarding(
            businessName: 'Boutique Awa',
            businessType: 'Commerce',
          ),
          throwsA(same(failure)),
        );

        verify(
          () => completeOnboarding(
            businessName: 'Boutique Awa',
            businessType: 'Commerce',
            registrationNumber: null,
            businessDescription: null,
          ),
        ).called(1);

        verifyNoMoreInteractions(completeOnboarding);
      });
    });

    group('signOut', () {
      test('dÃ©lÃ¨gue correctement la dÃ©connexion au Use Case', () async {
        when(
          () => signOut(),
        ).thenAnswer((_) async {});

        await controller.signOut();

        verify(() => signOut()).called(1);
        verifyNoMoreInteractions(signOut);
      });

      test('propage les erreurs de dÃ©connexion', () async {
        final failure = Exception('Erreur de dÃ©connexion');

        when(
          () => signOut(),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.signOut(),
          throwsA(same(failure)),
        );

        verify(() => signOut()).called(1);
        verifyNoMoreInteractions(signOut);
      });
    });
  });
}
