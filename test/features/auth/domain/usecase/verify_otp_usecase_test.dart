import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:sebgo_pay/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:sebgo_pay/features/auth/domain/usecase/verify_otp_usecase.dart';

class MockAuthSessionRepository extends Mock implements AuthSessionRepository {}

void main() {
  late MockAuthSessionRepository repository;
  late VerifyOtpUseCase useCase;

  setUp(() {
    repository = MockAuthSessionRepository();
    useCase = VerifyOtpUseCase(repository);
  });

  group('VerifyOtpUseCase', () {
    const phone = '+22670000000';

    test('retourne true lorsque le code OTP est valide', () async {
      when(
        () => repository.verifyOtp(
          phone: phone,
          token: '123456',
        ),
      ).thenAnswer((_) async => true);

      await expectLater(
        useCase(
          phone: phone,
          token: '123456',
        ),
        completion(isTrue),
      );

      verify(
        () => repository.verifyOtp(
          phone: phone,
          token: '123456',
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('retourne false lorsque le code OTP est invalide', () async {
      when(
        () => repository.verifyOtp(
          phone: phone,
          token: '000000',
        ),
      ).thenAnswer((_) async => false);

      await expectLater(
        useCase(
          phone: phone,
          token: '000000',
        ),
        completion(isFalse),
      );

      verify(
        () => repository.verifyOtp(
          phone: phone,
          token: '000000',
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });

    test('propage les erreurs du repository', () async {
      final failure = Exception('OTP verification failed');

      when(
        () => repository.verifyOtp(
          phone: phone,
          token: '123456',
        ),
      ).thenAnswer((_) async {
        throw failure;
      });

      await expectLater(
        useCase(
          phone: phone,
          token: '123456',
        ),
        throwsA(same(failure)),
      );

      verify(
        () => repository.verifyOtp(
          phone: phone,
          token: '123456',
        ),
      ).called(1);

      verifyNoMoreInteractions(repository);
    });
  });
}
