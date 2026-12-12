import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/entities/customer_access_state.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/account_pin_repository.dart';
import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/check_customer_access_usecase.dart';

class MockAuthSessionRepository extends Mock implements AuthSessionRepository {}

class MockAccountPinRepository extends Mock implements AccountPinRepository {}

void main() {
  late MockAuthSessionRepository sessionRepository;
  late MockAccountPinRepository accountPinRepository;
  late CheckCustomerAccessUseCase useCase;

  setUp(() {
    sessionRepository = MockAuthSessionRepository();
    accountPinRepository = MockAccountPinRepository();

    useCase = CheckCustomerAccessUseCase(
      sessionRepository,
      accountPinRepository,
    );
  });

  group('CheckCustomerAccessUseCase', () {
    test('refuse une session absente', () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, CustomerAccessState.unauthenticated);

      verify(() => sessionRepository.hasActiveSession()).called(1);

      verifyNever(() => sessionRepository.getCurrentUserRole());
      verifyNever(() => sessionRepository.isCurrentUserActive());
      verifyNever(() => accountPinRepository.hasAccountPinConfigured());

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('refuse un profil absent', () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => null);

      final result = await useCase();

      expect(result, CustomerAccessState.profileMissing);

      verify(() => sessionRepository.hasActiveSession()).called(1);
      verify(() => sessionRepository.getCurrentUserRole()).called(1);

      verifyNever(() => sessionRepository.isCurrentUserActive());
      verifyNever(() => accountPinRepository.hasAccountPinConfigured());

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('refuse un rôle vide ou composé uniquement d espaces', () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => '   ');

      final result = await useCase();

      expect(result, CustomerAccessState.profileMissing);

      verify(() => sessionRepository.hasActiveSession()).called(1);
      verify(() => sessionRepository.getCurrentUserRole()).called(1);

      verifyNever(() => sessionRepository.isCurrentUserActive());
      verifyNever(() => accountPinRepository.hasAccountPinConfigured());

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('refuse un rôle non autorisé', () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => 'admin');

      final result = await useCase();

      expect(result, CustomerAccessState.unauthorizedRole);

      verify(() => sessionRepository.hasActiveSession()).called(1);
      verify(() => sessionRepository.getCurrentUserRole()).called(1);

      verifyNever(() => sessionRepository.isCurrentUserActive());
      verifyNever(() => accountPinRepository.hasAccountPinConfigured());

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('refuse un compte inactif avant de vérifier son PIN', () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => 'customer');

      when(
        () => sessionRepository.isCurrentUserActive(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, CustomerAccessState.inactive);

      verifyInOrder([
        () => sessionRepository.hasActiveSession(),
        () => sessionRepository.getCurrentUserRole(),
        () => sessionRepository.isCurrentUserActive(),
      ]);

      verifyNever(() => accountPinRepository.hasAccountPinConfigured());

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('demande le PIN à un client actif sans PIN configuré', () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => 'customer');

      when(
        () => sessionRepository.isCurrentUserActive(),
      ).thenAnswer((_) async => true);

      when(
        () => accountPinRepository.hasAccountPinConfigured(),
      ).thenAnswer((_) async => false);

      final result = await useCase();

      expect(result, CustomerAccessState.pinSetupRequired);

      verifyInOrder([
        () => sessionRepository.hasActiveSession(),
        () => sessionRepository.getCurrentUserRole(),
        () => sessionRepository.isCurrentUserActive(),
        () => accountPinRepository.hasAccountPinConfigured(),
      ]);

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('autorise un client actif possédant son PIN', () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => 'customer');

      when(
        () => sessionRepository.isCurrentUserActive(),
      ).thenAnswer((_) async => true);

      when(
        () => accountPinRepository.hasAccountPinConfigured(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, CustomerAccessState.authenticated);

      verifyInOrder([
        () => sessionRepository.hasActiveSession(),
        () => sessionRepository.getCurrentUserRole(),
        () => sessionRepository.isCurrentUserActive(),
        () => accountPinRepository.hasAccountPinConfigured(),
      ]);

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('autorise un marchand actif dans les fonctionnalités client',
        () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => 'merchant');

      when(
        () => sessionRepository.isCurrentUserActive(),
      ).thenAnswer((_) async => true);

      when(
        () => accountPinRepository.hasAccountPinConfigured(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, CustomerAccessState.merchantAuthenticated);

      verifyInOrder([
        () => sessionRepository.hasActiveSession(),
        () => sessionRepository.getCurrentUserRole(),
        () => sessionRepository.isCurrentUserActive(),
        () => accountPinRepository.hasAccountPinConfigured(),
      ]);

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('normalise le rôle marchand avant de vérifier les accès', () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => ' MERCHANT ');

      when(
        () => sessionRepository.isCurrentUserActive(),
      ).thenAnswer((_) async => true);

      when(
        () => accountPinRepository.hasAccountPinConfigured(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, CustomerAccessState.merchantAuthenticated);

      verifyInOrder([
        () => sessionRepository.hasActiveSession(),
        () => sessionRepository.getCurrentUserRole(),
        () => sessionRepository.isCurrentUserActive(),
        () => accountPinRepository.hasAccountPinConfigured(),
      ]);

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('normalise également le rôle client', () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => ' CUSTOMER ');

      when(
        () => sessionRepository.isCurrentUserActive(),
      ).thenAnswer((_) async => true);

      when(
        () => accountPinRepository.hasAccountPinConfigured(),
      ).thenAnswer((_) async => true);

      final result = await useCase();

      expect(result, CustomerAccessState.authenticated);

      verifyInOrder([
        () => sessionRepository.hasActiveSession(),
        () => sessionRepository.getCurrentUserRole(),
        () => sessionRepository.isCurrentUserActive(),
        () => accountPinRepository.hasAccountPinConfigured(),
      ]);

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('retourne error en cas d exception de vérification de session',
        () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async {
        throw Exception('Session verification failed');
      });

      final result = await useCase();

      expect(result, CustomerAccessState.error);

      verify(() => sessionRepository.hasActiveSession()).called(1);

      verifyNever(() => sessionRepository.getCurrentUserRole());
      verifyNever(() => sessionRepository.isCurrentUserActive());
      verifyNever(() => accountPinRepository.hasAccountPinConfigured());

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('retourne error en cas d exception lors de la récupération du rôle',
        () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async {
        throw Exception('Role retrieval failed');
      });

      final result = await useCase();

      expect(result, CustomerAccessState.error);

      verify(() => sessionRepository.hasActiveSession()).called(1);
      verify(() => sessionRepository.getCurrentUserRole()).called(1);

      verifyNever(() => sessionRepository.isCurrentUserActive());
      verifyNever(() => accountPinRepository.hasAccountPinConfigured());

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('retourne error en cas d exception lors de la vérification du compte',
        () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => 'customer');

      when(
        () => sessionRepository.isCurrentUserActive(),
      ).thenAnswer((_) async {
        throw Exception('Active profile verification failed');
      });

      final result = await useCase();

      expect(result, CustomerAccessState.error);

      verifyInOrder([
        () => sessionRepository.hasActiveSession(),
        () => sessionRepository.getCurrentUserRole(),
        () => sessionRepository.isCurrentUserActive(),
      ]);

      verifyNever(() => accountPinRepository.hasAccountPinConfigured());

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });

    test('retourne error en cas d exception lors de la vérification du PIN',
        () async {
      when(
        () => sessionRepository.hasActiveSession(),
      ).thenAnswer((_) async => true);

      when(
        () => sessionRepository.getCurrentUserRole(),
      ).thenAnswer((_) async => 'customer');

      when(
        () => sessionRepository.isCurrentUserActive(),
      ).thenAnswer((_) async => true);

      when(
        () => accountPinRepository.hasAccountPinConfigured(),
      ).thenAnswer((_) async {
        throw Exception('PIN verification failed');
      });

      final result = await useCase();

      expect(result, CustomerAccessState.error);

      verifyInOrder([
        () => sessionRepository.hasActiveSession(),
        () => sessionRepository.getCurrentUserRole(),
        () => sessionRepository.isCurrentUserActive(),
        () => accountPinRepository.hasAccountPinConfigured(),
      ]);

      verifyNoMoreInteractions(sessionRepository);
      verifyNoMoreInteractions(accountPinRepository);
    });
  });
}
