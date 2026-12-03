import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/auth/data/datasources/auth_session_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/data/repositories/auth_session_repository_impl.dart';

class FakeAuthSessionRemoteDataSource implements AuthSessionRemoteDataSource {
  String? phoneReceived;
  String? tokenReceived;
  bool? shouldCreateUserReceived;

  bool otpResult = true;
  bool sessionResult = true;
  String? roleResult = 'customer';
  bool activeResult = true;

  int signOutCalls = 0;
  Object? errorToThrow;

  @override
  Future<void> sendOtp({
    required String phone,
    required bool shouldCreateUser,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;

    phoneReceived = phone;
    shouldCreateUserReceived = shouldCreateUser;
  }

  @override
  Future<bool> verifyOtp({
    required String phone,
    required String token,
  }) async {
    phoneReceived = phone;
    tokenReceived = token;
    return otpResult;
  }

  @override
  Future<bool> hasActiveSession() async => sessionResult;

  @override
  Future<String?> getCurrentUserRole() async => roleResult;

  @override
  Future<bool> isCurrentUserActive() async => activeResult;

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

void main() {
  late FakeAuthSessionRemoteDataSource dataSource;
  late AuthSessionRepositoryImpl repository;

  setUp(() {
    dataSource = FakeAuthSessionRemoteDataSource();
    repository = AuthSessionRepositoryImpl(dataSource);
  });

  test('transmet les paramètres de sendOtp', () async {
    await repository.sendOtp(
      phone: '+22670000000',
      shouldCreateUser: true,
    );

    expect(dataSource.phoneReceived, '+22670000000');
    expect(dataSource.shouldCreateUserReceived, true);
  });

  test('transmet les paramètres de verifyOtp', () async {
    final result = await repository.verifyOtp(
      phone: '+22670000000',
      token: '123456',
    );

    expect(result, true);
    expect(dataSource.phoneReceived, '+22670000000');
    expect(dataSource.tokenReceived, '123456');
  });

  test('retourne le résultat de vérification OTP', () async {
    dataSource.otpResult = false;

    expect(
      await repository.verifyOtp(
        phone: '+22670000000',
        token: '000000',
      ),
      false,
    );
  });

  test('transmet hasActiveSession', () async {
    expect(await repository.hasActiveSession(), true);

    dataSource.sessionResult = false;
    expect(await repository.hasActiveSession(), false);
  });

  test('transmet getCurrentUserRole', () async {
    expect(await repository.getCurrentUserRole(), 'customer');

    dataSource.roleResult = 'merchant';
    expect(await repository.getCurrentUserRole(), 'merchant');
  });

  test('transmet isCurrentUserActive', () async {
    expect(await repository.isCurrentUserActive(), true);

    dataSource.activeResult = false;
    expect(await repository.isCurrentUserActive(), false);
  });

  test('retourne null lorsque le rôle est absent', () async {
    dataSource.roleResult = null;

    expect(await repository.getCurrentUserRole(), isNull);
  });

  test('propage une erreur de sendOtp', () async {
    final expectedError = StateError('Erreur OTP');
    dataSource.errorToThrow = expectedError;

    await expectLater(
      repository.sendOtp(
        phone: '+22670000000',
        shouldCreateUser: true,
      ),
      throwsA(same(expectedError)),
    );
  });

  test('transmet signOut', () async {
    await repository.signOut();

    expect(dataSource.signOutCalls, 1);
  });
}
