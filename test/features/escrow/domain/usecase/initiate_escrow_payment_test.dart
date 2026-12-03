import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_status.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/public_escrow_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/repositories/escrow_repository.dart';
import 'package:sebgo_pay/features/escrow/domain/usecase/initiate_escrow_payment.dart';

class FakeEscrowRepository implements EscrowRepository {
  String? receivedToken;
  String? receivedPhone;
  String? receivedCountry;
  String? receivedMethod;

  @override
  Future<PublicEscrowEntity> getPublicEscrow(String paymentToken) {
    throw UnimplementedError();
  }

  @override
  Future<PaymentAttemptEntity> initiatePayment({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  }) async {
    receivedToken = paymentToken;
    receivedPhone = buyerPhone;
    receivedCountry = countryCode;
    receivedMethod = paymentMethod;

    return const PaymentAttemptEntity(
      status: PaymentAttemptStatus.pending,
      paymentMethod: 'WAVE_SN',
      country: 'SN',
    );
  }
}

void main() {
  late FakeEscrowRepository repository;
  late InitiateEscrowPayment useCase;

  const validToken = '123e4567-e89b-12d3-a456-426614174000';

  setUp(() {
    repository = FakeEscrowRepository();
    useCase = InitiateEscrowPayment(repository);
  });

  group('InitiateEscrowPayment', () {
    test('transmet les paramètres valides au repository', () async {
      await useCase(
        paymentToken: validToken,
        buyerPhone: '+221770000000',
        countryCode: 'sn',
        paymentMethod: 'wave_sn',
      );

      expect(repository.receivedToken, validToken);
      expect(repository.receivedPhone, '+221770000000');
      expect(repository.receivedCountry, 'SN');
      expect(repository.receivedMethod, 'WAVE_SN');
    });

    test('accepte un token hexadécimal de 32 caractères', () async {
      const token = '0123456789abcdef0123456789abcdef';

      await useCase(
        paymentToken: token,
        buyerPhone: '770000000',
        countryCode: 'SN',
        paymentMethod: 'WAVE_SN',
      );

      expect(repository.receivedToken, token);
    });

    test('rejette un token mal formé avec un code stable', () {
      expect(
        () => useCase(
          paymentToken: 'token-invalide',
          buyerPhone: '770000000',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.code,
            'code',
            'INVALID_PAYMENT_TOKEN',
          ),
        ),
      );
    });

    test('rejette un numéro vide avec un code stable', () {
      expect(
        () => useCase(
          paymentToken: validToken,
          buyerPhone: '   ',
          countryCode: 'SN',
          paymentMethod: 'WAVE_SN',
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.code,
            'code',
            'INVALID_BUYER_PHONE',
          ),
        ),
      );
    });

    test('rejette un code pays invalide avec un code stable', () {
      expect(
        () => useCase(
          paymentToken: validToken,
          buyerPhone: '770000000',
          countryCode: 'SEN',
          paymentMethod: 'WAVE_SN',
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.code,
            'code',
            'UNSUPPORTED_COUNTRY',
          ),
        ),
      );
    });

    test('rejette un moyen de paiement invalide avec un code stable', () {
      expect(
        () => useCase(
          paymentToken: validToken,
          buyerPhone: '770000000',
          countryCode: 'SN',
          paymentMethod: 'Wave Sénégal',
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.code,
            'code',
            'INVALID_PAYMENT_METHOD',
          ),
        ),
      );
    });
  });
}
