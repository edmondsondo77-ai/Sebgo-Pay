import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/auth/data/datasources/account_pin_remote_datasource.dart';
import 'package:sebgo_pay/features/auth/data/repositories/account_pin_repository_impl.dart';

class FakeAccountPinRemoteDataSource implements AccountPinRemoteDataSource {
  String? pinReceived;
  bool verifyResult = true;
  bool configuredResult = true;

  @override
  Future<bool> verifyAccountPin({required String pin}) async {
    pinReceived = pin;
    return verifyResult;
  }

  @override
  Future<bool> hasAccountPinConfigured() async => configuredResult;
}

void main() {
  late FakeAccountPinRemoteDataSource dataSource;
  late AccountPinRepositoryImpl repository;

  setUp(() {
    dataSource = FakeAccountPinRemoteDataSource();
    repository = AccountPinRepositoryImpl(dataSource);
  });

  test('transmet le PIN à la source distante', () async {
    expect(
      await repository.verifyAccountPin(pin: '1234'),
      true,
    );
    expect(dataSource.pinReceived, '1234');
  });

  test('retourne false si le PIN est incorrect', () async {
    dataSource.verifyResult = false;

    expect(
      await repository.verifyAccountPin(pin: '0000'),
      false,
    );
  });

  test('transmet la vérification de configuration du PIN', () async {
    expect(await repository.hasAccountPinConfigured(), true);

    dataSource.configuredResult = false;
    expect(await repository.hasAccountPinConfigured(), false);
  });
}
