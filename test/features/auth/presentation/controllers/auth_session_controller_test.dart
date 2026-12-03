import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/usecase/check_active_session_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/has_account_pin_configured_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/get_current_user_role_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/send_otp_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/sign_out_usecase.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/verify_otp_usecase.dart';
import 'package:sebgo_pay/features/auth/presentation/controllers/auth_session_controller.dart';

class MockSendOtpUseCase extends Mock implements SendOtpUseCase {}

class MockVerifyOtpUseCase extends Mock implements VerifyOtpUseCase {}

class MockCheckActiveSessionUseCase extends Mock
    implements CheckActiveSessionUseCase {}

class MockGetCurrentUserRoleUseCase extends Mock
    implements GetCurrentUserRoleUseCase {}

class MockSignOutUseCase extends Mock implements SignOutUseCase {}

class MockHasAccountPinConfiguredUseCase extends Mock
    implements HasAccountPinConfiguredUseCase {}

void main() {
  late MockSendOtpUseCase sendOtp;
  late MockVerifyOtpUseCase verifyOtp;
  late MockCheckActiveSessionUseCase checkSession;
  late MockGetCurrentUserRoleUseCase getRole;
  late MockSignOutUseCase signOut;
  late MockHasAccountPinConfiguredUseCase hasAccountPinConfigured;
  late AuthSessionController controller;

  const phone = '+22670000000';
  const validToken = '123456';
  const invalidToken = '000000';

  setUp(() {
    sendOtp = MockSendOtpUseCase();
    verifyOtp = MockVerifyOtpUseCase();
    checkSession = MockCheckActiveSessionUseCase();
    getRole = MockGetCurrentUserRoleUseCase();
    signOut = MockSignOutUseCase();
    hasAccountPinConfigured = MockHasAccountPinConfiguredUseCase();

    controller = AuthSessionController(
      sendOtpUseCase: sendOtp,
      verifyOtpUseCase: verifyOtp,
      checkActiveSessionUseCase: checkSession,
      getCurrentUserRoleUseCase: getRole,
      hasAccountPinConfiguredUseCase: hasAccountPinConfigured,
      signOutUseCase: signOut,
    );
  });

  group('AuthSessionController', () {
    group('sendOtp', () {
      test('transmet les paramètres pour un nouvel utilisateur', () async {
        when(
          () => sendOtp(
            phone: phone,
            shouldCreateUser: true,
          ),
        ).thenAnswer((_) async {});

        await controller.sendOtp(
          phone: phone,
          shouldCreateUser: true,
        );

        verify(
          () => sendOtp(
            phone: phone,
            shouldCreateUser: true,
          ),
        ).called(1);

        verifyNoMoreInteractions(sendOtp);
      });

      test('transmet les paramètres pour un utilisateur existant', () async {
        when(
          () => sendOtp(
            phone: phone,
            shouldCreateUser: false,
          ),
        ).thenAnswer((_) async {});

        await controller.sendOtp(
          phone: phone,
          shouldCreateUser: false,
        );

        verify(
          () => sendOtp(
            phone: phone,
            shouldCreateUser: false,
          ),
        ).called(1);

        verifyNoMoreInteractions(sendOtp);
      });

      test('propage les erreurs du Use Case', () async {
        final failure = Exception('Erreur OTP');

        when(
          () => sendOtp(
            phone: phone,
            shouldCreateUser: false,
          ),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.sendOtp(
            phone: phone,
            shouldCreateUser: false,
          ),
          throwsA(same(failure)),
        );

        verify(
          () => sendOtp(
            phone: phone,
            shouldCreateUser: false,
          ),
        ).called(1);

        verifyNoMoreInteractions(sendOtp);
      });
    });

    group('verifyOtp', () {
      test('retourne true lorsque le OTP est vérifié', () async {
        when(
          () => verifyOtp(
            phone: phone,
            token: validToken,
          ),
        ).thenAnswer((_) async => true);

        final result = await controller.verifyOtp(
          phone: phone,
          token: validToken,
        );

        expect(result, isTrue);

        verify(
          () => verifyOtp(
            phone: phone,
            token: validToken,
          ),
        ).called(1);

        verifyNoMoreInteractions(verifyOtp);
      });

      test('retourne false lorsque le OTP est refusé', () async {
        when(
          () => verifyOtp(
            phone: phone,
            token: invalidToken,
          ),
        ).thenAnswer((_) async => false);

        final result = await controller.verifyOtp(
          phone: phone,
          token: invalidToken,
        );

        expect(result, isFalse);

        verify(
          () => verifyOtp(
            phone: phone,
            token: invalidToken,
          ),
        ).called(1);

        verifyNoMoreInteractions(verifyOtp);
      });

      test('propage les erreurs du Use Case', () async {
        final failure = Exception('Erreur de vérification OTP');

        when(
          () => verifyOtp(
            phone: phone,
            token: validToken,
          ),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.verifyOtp(
            phone: phone,
            token: validToken,
          ),
          throwsA(same(failure)),
        );

        verify(
          () => verifyOtp(
            phone: phone,
            token: validToken,
          ),
        ).called(1);

        verifyNoMoreInteractions(verifyOtp);
      });
    });

    group('hasActiveSession', () {
      test('retourne true lorsque la session est active', () async {
        when(
          () => checkSession(),
        ).thenAnswer((_) async => true);

        final result = await controller.hasActiveSession();

        expect(result, isTrue);

        verify(() => checkSession()).called(1);
        verifyNoMoreInteractions(checkSession);
      });

      test('retourne false lorsqu aucune session est active', () async {
        when(
          () => checkSession(),
        ).thenAnswer((_) async => false);

        final result = await controller.hasActiveSession();

        expect(result, isFalse);

        verify(() => checkSession()).called(1);
        verifyNoMoreInteractions(checkSession);
      });

      test('propage les erreurs du Use Case', () async {
        final failure = Exception('Erreur de session');

        when(
          () => checkSession(),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.hasActiveSession(),
          throwsA(same(failure)),
        );

        verify(() => checkSession()).called(1);
        verifyNoMoreInteractions(checkSession);
      });
    });

    group('getCurrentUserRole', () {
      test('retourne merchant lorsque le rôle est merchant', () async {
        when(
          () => getRole(),
        ).thenAnswer((_) async => 'merchant');

        final result = await controller.getCurrentUserRole();

        expect(result, 'merchant');

        verify(() => getRole()).called(1);
        verifyNoMoreInteractions(getRole);
      });

      test('retourne customer lorsque le rôle est customer', () async {
        when(
          () => getRole(),
        ).thenAnswer((_) async => 'customer');

        final result = await controller.getCurrentUserRole();

        expect(result, 'customer');

        verify(() => getRole()).called(1);
        verifyNoMoreInteractions(getRole);
      });

      test('retourne null lorsque le rôle est absent', () async {
        when(
          () => getRole(),
        ).thenAnswer((_) async => null);

        final result = await controller.getCurrentUserRole();

        expect(result, isNull);

        verify(() => getRole()).called(1);
        verifyNoMoreInteractions(getRole);
      });

      test('propage les erreurs du Use Case', () async {
        final failure = Exception('Erreur de récupération du rôle');

        when(
          () => getRole(),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.getCurrentUserRole(),
          throwsA(same(failure)),
        );

        verify(() => getRole()).called(1);
        verifyNoMoreInteractions(getRole);
      });
    });

    group('hasAccountPinConfigured', () {
      test('retourne true lorsque le PIN du compte est configure', () async {
        when(
          () => hasAccountPinConfigured(),
        ).thenAnswer((_) async => true);

        final result = await controller.hasAccountPinConfigured();

        expect(result, isTrue);

        verify(() => hasAccountPinConfigured()).called(1);
        verifyNoMoreInteractions(hasAccountPinConfigured);
      });

      test('retourne false lorsque le PIN du compte est absent', () async {
        when(
          () => hasAccountPinConfigured(),
        ).thenAnswer((_) async => false);

        final result = await controller.hasAccountPinConfigured();

        expect(result, isFalse);

        verify(() => hasAccountPinConfigured()).called(1);
        verifyNoMoreInteractions(hasAccountPinConfigured);
      });

      test('propage les erreurs du Use Case PIN', () async {
        final failure = Exception('Erreur de verification du PIN');

        when(
          () => hasAccountPinConfigured(),
        ).thenAnswer((_) async {
          throw failure;
        });

        await expectLater(
          controller.hasAccountPinConfigured(),
          throwsA(same(failure)),
        );

        verify(() => hasAccountPinConfigured()).called(1);
        verifyNoMoreInteractions(hasAccountPinConfigured);
      });
    });
    group('signOut', () {
      test('délègue correctement la déconnexion au Use Case', () async {
        when(
          () => signOut(),
        ).thenAnswer((_) async {});

        await controller.signOut();

        verify(() => signOut()).called(1);
        verifyNoMoreInteractions(signOut);
      });

      test('propage les erreurs du Use Case', () async {
        final failure = Exception('Erreur de déconnexion');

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
