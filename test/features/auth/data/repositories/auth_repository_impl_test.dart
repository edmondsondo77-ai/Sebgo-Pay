import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/data/repositories/auth_repository_impl.dart';

/// Faux DataSource : aucune communication réelle avec Supabase.
class FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  final List<String> calls = [];

  Object? errorToThrow;

  String? receivedPhone;
  bool? receivedShouldCreateUser;
  String? receivedToken;
  String? receivedPin;

  String? receivedBusinessName;
  String? receivedBusinessType;
  String? receivedRegistrationNumber;
  String? receivedBusinessDescription;

  bool verifyOtpResult = true;
  bool activeSessionResult = true;
  bool activeUserResult = true;
  bool onboardingCompleteResult = true;
  bool verifyPinResult = true;
  bool accountPinConfiguredResult = true;

  String? currentUserRole = 'customer';

  String merchantOnboardingResult = 'onboarding-test-001';

  void _record(String method) {
    calls.add(method);

    if (errorToThrow != null) {
      throw errorToThrow!;
    }
  }

  @override
  Future<void> sendOtp({
    required String phone,
    required bool shouldCreateUser,
  }) async {
    receivedPhone = phone;
    receivedShouldCreateUser = shouldCreateUser;
    _record('sendOtp');
  }

  @override
  Future<bool> verifyOtp({
    required String phone,
    required String token,
  }) async {
    receivedPhone = phone;
    receivedToken = token;
    _record('verifyOtp');
    return verifyOtpResult;
  }

  @override
  Future<bool> hasActiveSession() async {
    _record('hasActiveSession');
    return activeSessionResult;
  }

  @override
  Future<String?> getCurrentUserRole() async {
    _record('getCurrentUserRole');
    return currentUserRole;
  }

  @override
  Future<bool> isCurrentUserActive() async {
    _record('isCurrentUserActive');
    return activeUserResult;
  }

  @override
  Future<void> signOut() async {
    _record('signOut');
  }

  @override
  Future<bool> isMerchantOnboardingComplete() async {
    _record('isMerchantOnboardingComplete');
    return onboardingCompleteResult;
  }

  @override
  Future<bool> verifyAccountPin({
    required String pin,
  }) async {
    receivedPin = pin;
    _record('verifyAccountPin');
    return verifyPinResult;
  }

  @override
  Future<bool> hasAccountPinConfigured() async {
    _record('hasAccountPinConfigured');
    return accountPinConfiguredResult;
  }

  @override
  Future<String> completeMerchantOnboarding({
    required String businessName,
    required String businessType,
    String? registrationNumber,
    String? businessDescription,
  }) async {
    receivedBusinessName = businessName;
    receivedBusinessType = businessType;
    receivedRegistrationNumber = registrationNumber;
    receivedBusinessDescription = businessDescription;
    _record('completeMerchantOnboarding');
    return merchantOnboardingResult;
  }
}

void main() {
  late FakeAuthRemoteDataSource fakeRemoteDataSource;
  late AuthRepositoryImpl repository;

  setUp(() {
    fakeRemoteDataSource = FakeAuthRemoteDataSource();
    repository = AuthRepositoryImpl(fakeRemoteDataSource);
  });

  group('AuthRepositoryImpl', () {
    test('transmet correctement les paramètres de sendOtp', () async {
      await repository.sendOtp(
        phone: '+22670123456',
        shouldCreateUser: true,
      );

      expect(fakeRemoteDataSource.calls, ['sendOtp']);
      expect(fakeRemoteDataSource.receivedPhone, '+22670123456');
      expect(fakeRemoteDataSource.receivedShouldCreateUser, isTrue);
    });

    test('délègue verifyOtp et retourne son résultat', () async {
      fakeRemoteDataSource.verifyOtpResult = false;

      final result = await repository.verifyOtp(
        phone: '+22670123456',
        token: '123456',
      );

      expect(result, isFalse);
      expect(fakeRemoteDataSource.calls, ['verifyOtp']);
      expect(fakeRemoteDataSource.receivedPhone, '+22670123456');
      expect(fakeRemoteDataSource.receivedToken, '123456');
    });

    test('retourne le résultat de hasActiveSession', () async {
      fakeRemoteDataSource.activeSessionResult = false;

      final result = await repository.hasActiveSession();

      expect(result, isFalse);
      expect(fakeRemoteDataSource.calls, ['hasActiveSession']);
    });

    test('retourne le rôle de getCurrentUserRole', () async {
      fakeRemoteDataSource.currentUserRole = 'merchant';

      final result = await repository.getCurrentUserRole();

      expect(result, 'merchant');
      expect(fakeRemoteDataSource.calls, ['getCurrentUserRole']);
    });

    test('retourne null lorsque le rôle est absent', () async {
      fakeRemoteDataSource.currentUserRole = null;

      final result = await repository.getCurrentUserRole();

      expect(result, isNull);
      expect(fakeRemoteDataSource.calls, ['getCurrentUserRole']);
    });

    test('retourne le statut actif du compte', () async {
      fakeRemoteDataSource.activeUserResult = false;

      final result = await repository.isCurrentUserActive();

      expect(result, isFalse);
      expect(fakeRemoteDataSource.calls, ['isCurrentUserActive']);
    });

    test('délègue correctement signOut', () async {
      await repository.signOut();

      expect(fakeRemoteDataSource.calls, ['signOut']);
    });

    test('retourne le statut de validation de onboarding marchand', () async {
      fakeRemoteDataSource.onboardingCompleteResult = false;

      final result = await repository.isMerchantOnboardingComplete();

      expect(result, isFalse);
      expect(
        fakeRemoteDataSource.calls,
        ['isMerchantOnboardingComplete'],
      );
    });

    test('transmet correctement le PIN du compte', () async {
      fakeRemoteDataSource.verifyPinResult = false;

      final result = await repository.verifyAccountPin(
        pin: '2580',
      );

      expect(result, isFalse);
      expect(fakeRemoteDataSource.receivedPin, '2580');
      expect(fakeRemoteDataSource.calls, ['verifyAccountPin']);
    });

    test('retourne le statut de configuration du PIN du compte', () async {
      fakeRemoteDataSource.accountPinConfiguredResult = false;

      final result = await repository.hasAccountPinConfigured();

      expect(result, isFalse);
      expect(fakeRemoteDataSource.calls, ['hasAccountPinConfigured']);
    });

    test('transmet toutes les informations de onboarding marchand', () async {
      final result = await repository.completeMerchantOnboarding(
        businessName: 'SebGo Commerce',
        businessType: 'Commerce',
        registrationNumber: 'BF-2026-001',
        businessDescription: 'Activité commerciale',
      );

      expect(result, 'onboarding-test-001');
      expect(fakeRemoteDataSource.receivedBusinessName, 'SebGo Commerce');
      expect(fakeRemoteDataSource.receivedBusinessType, 'Commerce');
      expect(
        fakeRemoteDataSource.receivedRegistrationNumber,
        'BF-2026-001',
      );
      expect(
        fakeRemoteDataSource.receivedBusinessDescription,
        'Activité commerciale',
      );

      expect(
        fakeRemoteDataSource.calls,
        ['completeMerchantOnboarding'],
      );
    });

    test('accepte les informations facultatives nulles pour onboarding',
        () async {
      await repository.completeMerchantOnboarding(
        businessName: 'SebGo Commerce',
        businessType: 'Commerce',
      );

      expect(fakeRemoteDataSource.receivedRegistrationNumber, isNull);
      expect(fakeRemoteDataSource.receivedBusinessDescription, isNull);
      expect(
        fakeRemoteDataSource.calls,
        ['completeMerchantOnboarding'],
      );
    });

    group('propagation des exceptions', () {
      test('propage une erreur de sendOtp', () async {
        final expectedError = StateError('Erreur OTP');
        fakeRemoteDataSource.errorToThrow = expectedError;

        await expectLater(
          repository.sendOtp(
            phone: '+22670123456',
            shouldCreateUser: true,
          ),
          throwsA(same(expectedError)),
        );

        expect(fakeRemoteDataSource.calls, ['sendOtp']);
      });

      test('propage une erreur de onboarding marchand', () async {
        final expectedError = StateError('Erreur onboarding');
        fakeRemoteDataSource.errorToThrow = expectedError;

        await expectLater(
          repository.completeMerchantOnboarding(
            businessName: 'SebGo Commerce',
            businessType: 'Commerce',
          ),
          throwsA(same(expectedError)),
        );

        expect(
          fakeRemoteDataSource.calls,
          ['completeMerchantOnboarding'],
        );
      });
    });
  });
}
