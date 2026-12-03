import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/entities/merchant_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_active_session_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_merchant_access_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_onboarding_status_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_current_user_role_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_active_profile_usecase.dart';

class MockCheckActiveSessionUseCase extends Mock
    implements CheckActiveSessionUseCase {}

class MockGetCurrentUserRoleUseCase extends Mock
    implements GetCurrentUserRoleUseCase {}

class MockCheckOnboardingStatusUseCase extends Mock
    implements CheckOnboardingStatusUseCase {}

class MockCheckActiveProfileUseCase extends Mock
    implements CheckActiveProfileUseCase {}

void main() {
  late MockCheckActiveSessionUseCase checkActiveSession;
  late MockGetCurrentUserRoleUseCase getCurrentUserRole;
  late MockCheckOnboardingStatusUseCase checkOnboardingStatus;
  late MockCheckActiveProfileUseCase checkActiveProfile;
  late CheckMerchantAccessUseCase useCase;

  setUp(() {
    checkActiveSession = MockCheckActiveSessionUseCase();
    getCurrentUserRole = MockGetCurrentUserRoleUseCase();
    checkOnboardingStatus = MockCheckOnboardingStatusUseCase();
    checkActiveProfile = MockCheckActiveProfileUseCase();

    useCase = CheckMerchantAccessUseCase(
      checkActiveSessionUseCase: checkActiveSession,
      getCurrentUserRoleUseCase: getCurrentUserRole,
      checkOnboardingStatusUseCase: checkOnboardingStatus,
      checkActiveProfileUseCase: checkActiveProfile,
    );
  });

  group('CheckMerchantAccessUseCase', () {
    test('refuse une session absente', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, MerchantAccessState.unauthenticated);

      verify(() => checkActiveSession()).called(1);

      verifyNever(() => getCurrentUserRole());
      verifyNever(() => checkActiveProfile());
      verifyNever(() => checkOnboardingStatus());

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('retourne profileMissing si le profil est absent', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => null);

      final result = await useCase();

      expect(result, MerchantAccessState.profileMissing);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
      ]);

      verifyNever(() => checkActiveProfile());
      verifyNever(() => checkOnboardingStatus());

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('refuse un rôle différent de merchant', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => 'customer');

      final result = await useCase();

      expect(result, MerchantAccessState.unauthorizedRole);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
      ]);

      verifyNever(() => checkActiveProfile());
      verifyNever(() => checkOnboardingStatus());

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('considère un rôle vide comme un profil manquant', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => '');

      final result = await useCase();

      expect(result, MerchantAccessState.profileMissing);

      verify(() => checkActiveSession()).called(1);
      verify(() => getCurrentUserRole()).called(1);

      verifyNever(() => checkActiveProfile());
      verifyNever(() => checkOnboardingStatus());

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test(
        'considère un rôle composé uniquement d’espaces comme un profil manquant',
        () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => '   ');

      final result = await useCase();

      expect(result, MerchantAccessState.profileMissing);

      verify(() => checkActiveSession()).called(1);
      verify(() => getCurrentUserRole()).called(1);

      verifyNever(() => checkActiveProfile());
      verifyNever(() => checkOnboardingStatus());

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('accepte le rôle merchant sans distinction de casse', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => 'MERCHANT');

      when(
        () => checkActiveProfile(),
      ).thenAnswer((_) async => true);

      when(
        () => checkOnboardingStatus(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, MerchantAccessState.authenticated);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
        () => checkActiveProfile(),
        () => checkOnboardingStatus(),
      ]);

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('accepte un rôle merchant entouré d’espaces', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => ' MERCHANT ');

      when(
        () => checkActiveProfile(),
      ).thenAnswer((_) async => true);

      when(
        () => checkOnboardingStatus(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, MerchantAccessState.authenticated);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
        () => checkActiveProfile(),
        () => checkOnboardingStatus(),
      ]);

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('refuse un marchand dont le compte est inactif', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => 'merchant');

      when(
        () => checkActiveProfile(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, MerchantAccessState.inactive);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
        () => checkActiveProfile(),
      ]);

      verifyNever(() => checkOnboardingStatus());

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('retourne onboardingIncomplete si onboarding non terminé', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => 'merchant');

      when(
        () => checkActiveProfile(),
      ).thenAnswer((_) async => true);

      when(
        () => checkOnboardingStatus(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, MerchantAccessState.onboardingIncomplete);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
        () => checkActiveProfile(),
        () => checkOnboardingStatus(),
      ]);

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('retourne authenticated si toutes les vérifications réussissent',
        () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => 'merchant');

      when(
        () => checkActiveProfile(),
      ).thenAnswer((_) async => true);

      when(
        () => checkOnboardingStatus(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, MerchantAccessState.authenticated);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
        () => checkActiveProfile(),
        () => checkOnboardingStatus(),
      ]);

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('retourne error si la vérification de session échoue', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async {
        throw Exception('Session verification failed');
      });

      final result = await useCase();

      expect(result, MerchantAccessState.error);

      verify(() => checkActiveSession()).called(1);

      verifyNever(() => getCurrentUserRole());
      verifyNever(() => checkActiveProfile());
      verifyNever(() => checkOnboardingStatus());

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('retourne error si la récupération du rôle échoue', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async {
        throw Exception('Role retrieval failed');
      });

      final result = await useCase();

      expect(result, MerchantAccessState.error);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
      ]);

      verifyNever(() => checkActiveProfile());
      verifyNever(() => checkOnboardingStatus());

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('retourne error si la vérification du profil échoue', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => 'merchant');

      when(
        () => checkActiveProfile(),
      ).thenAnswer((_) async {
        throw Exception('Profile verification failed');
      });

      final result = await useCase();

      expect(result, MerchantAccessState.error);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
        () => checkActiveProfile(),
      ]);

      verifyNever(() => checkOnboardingStatus());

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });

    test('retourne error si la vérification onboarding échoue', () async {
      when(
        () => checkActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => getCurrentUserRole(),
      ).thenAnswer((_) async => 'merchant');

      when(
        () => checkActiveProfile(),
      ).thenAnswer((_) async => true);

      when(
        () => checkOnboardingStatus(),
      ).thenAnswer((_) async {
        throw Exception('Onboarding verification failed');
      });

      final result = await useCase();

      expect(result, MerchantAccessState.error);

      verifyInOrder([
        () => checkActiveSession(),
        () => getCurrentUserRole(),
        () => checkActiveProfile(),
        () => checkOnboardingStatus(),
      ]);

      verifyNoMoreInteractions(checkActiveSession);
      verifyNoMoreInteractions(getCurrentUserRole);
      verifyNoMoreInteractions(checkActiveProfile);
      verifyNoMoreInteractions(checkOnboardingStatus);
    });
  });
}
