import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/send_otp_usecase.dart';

class MockAuthSessionRepository extends Mock implements AuthSessionRepository {}

void main() {
  late MockAuthSessionRepository repository;
  late SendOtpUseCase useCase;

  setUp(() {
    repository = MockAuthSessionRepository();
    useCase = SendOtpUseCase(repository);
  });

  group('SendOtpUseCase', () {
    const phone = '+22670000000';

    test('envoie un OTP pour un nouvel utilisateur', () async {
      when(
        () => repository.sendOtp(
          phone: phone,
          shouldCreateUser: true,
        ),
      ).thenAnswer((_) async {});

      await expectLater(
        useCase(
          phone: phone,
          shouldCreateUser: true,
        ),
        completes,
      );

      verify(
        () => repository.sendOtp(
          phone: phone,
          shouldCreateUser: true,
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('envoie un OTP pour un utilisateur existant', () async {
      when(
        () => repository.sendOtp(
          phone: phone,
          shouldCreateUser: false,
        ),
      ).thenAnswer((_) async {});

      await expectLater(
        useCase(
          phone: phone,
          shouldCreateUser: false,
        ),
        completes,
      );

      verify(
        () => repository.sendOtp(
          phone: phone,
          shouldCreateUser: false,
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage une exception du repository', () async {
      final failure = Exception('OTP sending failed');

      when(
        () => repository.sendOtp(
          phone: phone,
          shouldCreateUser: true,
        ),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(
          phone: phone,
          shouldCreateUser: true,
        ),
        throwsA(same(failure)),
      );

      verify(
        () => repository.sendOtp(
          phone: phone,
          shouldCreateUser: true,
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
