import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_entity.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_status.dart';

void main() {
  group('PaymentAttemptEntity', () {
    group('Getters de statut', () {
      test('isPending retourne true lorsque le statut est pending', () {
        const entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
        );

        expect(entity.isPending, isTrue);
        expect(entity.isSucceeded, isFalse);
        expect(entity.isFailed, isFalse);
        expect(entity.isExpired, isFalse);
      });

      test('isSucceeded retourne true lorsque le statut est succeeded', () {
        const entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.succeeded,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
        );

        expect(entity.isSucceeded, isTrue);
        expect(entity.isPending, isFalse);
        expect(entity.isFailed, isFalse);
        expect(entity.isExpired, isFalse);
      });

      test('isFailed retourne true lorsque le statut est failed', () {
        const entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.failed,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
        );

        expect(entity.isFailed, isTrue);
        expect(entity.isPending, isFalse);
        expect(entity.isSucceeded, isFalse);
        expect(entity.isExpired, isFalse);
      });

      test('isExpired retourne true lorsque le statut est expired', () {
        const entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.expired,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
        );

        expect(entity.isExpired, isTrue);
        expect(entity.isPending, isFalse);
        expect(entity.isSucceeded, isFalse);
        expect(entity.isFailed, isFalse);
      });
    });

    group('hasRedirectUrl', () {
      test('retourne true pour une URL valide', () {
        const entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          redirectUrl: 'https://checkout.example.com/pay/123',
          paymentMethod: 'WAVE_SN',
          country: 'SN',
        );

        expect(entity.hasRedirectUrl, isTrue);
      });

      test('retourne false lorsque redirectUrl est null', () {
        const entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
        );

        expect(entity.hasRedirectUrl, isFalse);
      });

      test('retourne false lorsque redirectUrl est vide', () {
        const entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          redirectUrl: '',
          paymentMethod: 'WAVE_SN',
          country: 'SN',
        );

        expect(entity.hasRedirectUrl, isFalse);
      });

      test('retourne false lorsque redirectUrl contient uniquement des espaces',
          () {
        const entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          redirectUrl: '   ',
          paymentMethod: 'WAVE_SN',
          country: 'SN',
        );

        expect(entity.hasRedirectUrl, isFalse);
      });
    });

    group('Construction', () {
      test('conserve les propriétés obligatoires et facultatives', () {
        final expiresAt = DateTime.utc(2026, 12, 1, 12);

        final entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.pending,
          reference: 'REF-123',
          providerTransactionId: 'PROVIDER-456',
          redirectUrl: 'https://checkout.example.com/pay/123',
          expiresAt: expiresAt,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
          message: 'Paiement en attente',
        );

        expect(entity.status, PaymentAttemptStatus.pending);
        expect(entity.reference, 'REF-123');
        expect(entity.providerTransactionId, 'PROVIDER-456');
        expect(entity.redirectUrl, 'https://checkout.example.com/pay/123');
        expect(entity.expiresAt, expiresAt);
        expect(entity.paymentMethod, 'WAVE_SN');
        expect(entity.country, 'SN');
        expect(entity.message, 'Paiement en attente');
      });

      test('accepte les propriétés facultatives absentes', () {
        const entity = PaymentAttemptEntity(
          status: PaymentAttemptStatus.creating,
          paymentMethod: 'WAVE_SN',
          country: 'SN',
        );

        expect(entity.reference, isNull);
        expect(entity.providerTransactionId, isNull);
        expect(entity.redirectUrl, isNull);
        expect(entity.expiresAt, isNull);
        expect(entity.message, isNull);
      });
    });
  });
}
