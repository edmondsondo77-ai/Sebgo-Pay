import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/escrow/data/models/payment_attempt_model.dart';
import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_status.dart';

void main() {
  group('PaymentAttemptModel.fromMap', () {
    test('convertit SUCCESS en succeeded', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'SUCCESS',
        'reference': 'SEBGO-123',
        'provider_transaction_id': 'PAXITY-456',
        'payment_method': 'WAVE_SN',
        'country': 'SN',
        'message': 'Paiement confirmÃ©.',
      });

      expect(result.status, PaymentAttemptStatus.succeeded);
      expect(result.isSucceeded, isTrue);
      expect(result.reference, 'SEBGO-123');
    });

    test('accepte Ã©galement SUCCEEDED', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'SUCCEEDED',
        'payment_method': 'WAVE_SN',
        'country': 'SN',
      });

      expect(result.status, PaymentAttemptStatus.succeeded);
    });

    test('convertit PENDING correctement', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
        'payment_method': 'WAVE_SN',
        'country': 'SN',
      });

      expect(result.status, PaymentAttemptStatus.pending);
      expect(result.isPending, isTrue);
    });

    test('accepte une rÃ©ponse EXISTING_PENDING sans mÃ©thode ni pays', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
        'reference': 'SEBGO-123',
        'provider_transaction_id': null,
        'message': 'Une transaction est dÃ©jÃ  en attente.',
      });

      expect(result.status, PaymentAttemptStatus.pending);
      expect(result.paymentMethod, '');
      expect(result.country, '');
      expect(result.reference, 'SEBGO-123');
    });

    test('convertit FAILED correctement', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'FAILED',
        'payment_method': 'WAVE_SN',
        'country': 'SN',
      });

      expect(result.status, PaymentAttemptStatus.failed);
      expect(result.isFailed, isTrue);
    });

    test('convertit EXPIRED correctement', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'EXPIRED',
        'payment_method': 'WAVE_SN',
        'country': 'SN',
      });

      expect(result.status, PaymentAttemptStatus.expired);
      expect(result.isExpired, isTrue);
    });

    test('convertit un statut inconnu sans le considÃ©rer comme rÃ©ussi', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'UNKNOWN_PROVIDER_STATUS',
      });

      expect(result.status, PaymentAttemptStatus.unknown);
      expect(result.isSucceeded, isFalse);
    });

    test('refuse un statut absent', () {
      expect(
        () => PaymentAttemptModel.fromMap({}),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse une date expiration invalide', () {
      expect(
        () => PaymentAttemptModel.fromMap({
          'status': 'PENDING',
          'expires_at': 'date-invalide',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('accepte une date expiration valide', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
        'expires_at': '2026-11-25T10:00:00Z',
      });

      expect(result.expiresAt, isNotNull);
    });

    test('convertit les champs facultatifs vides en null', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
        'reference': '',
        'provider_transaction_id': ' ',
        'redirect_url': '',
        'message': '',
      });

      expect(result.reference, isNull);
      expect(result.providerTransactionId, isNull);
      expect(result.redirectUrl, isNull);
      expect(result.message, isNull);
    });

    test('refuse un statut explicitement null', () {
      expect(
        () => PaymentAttemptModel.fromMap({'status': null}),
        throwsA(isA<FormatException>()),
      );
    });

    test('refuse un statut composé uniquement d espaces', () {
      expect(
        () => PaymentAttemptModel.fromMap({'status': '   '}),
        throwsA(isA<FormatException>()),
      );
    });

    test('accepte une date expiration absente', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
      });

      expect(result.expiresAt, isNull);
    });

    test('accepte une date expiration explicitement null', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
        'expires_at': null,
      });

      expect(result.expiresAt, isNull);
    });

    test('refuse une date expiration vide ou composée d espaces', () {
      expect(
        () => PaymentAttemptModel.fromMap({
          'status': 'PENDING',
          'expires_at': '   ',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('nettoie les espaces des champs textuels facultatifs', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
        'reference': '  SEBGO-123  ',
        'provider_transaction_id': '  PAXITY-456  ',
        'redirect_url': '  https://example.com/pay  ',
        'payment_method': '  WAVE_SN  ',
        'country': '  SN  ',
        'message': '  Paiement en attente.  ',
      });

      expect(result.reference, 'SEBGO-123');
      expect(result.providerTransactionId, 'PAXITY-456');
      expect(result.redirectUrl, 'https://example.com/pay');
      expect(result.paymentMethod, 'WAVE_SN');
      expect(result.country, 'SN');
      expect(result.message, 'Paiement en attente.');
    });

    test('convertit les champs facultatifs composés d espaces en null', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
        'reference': '   ',
        'provider_transaction_id': '   ',
        'redirect_url': '   ',
        'message': '   ',
        'payment_method': '   ',
        'country': '   ',
      });

      expect(result.reference, isNull);
      expect(result.providerTransactionId, isNull);
      expect(result.redirectUrl, isNull);
      expect(result.message, isNull);
      expect(result.paymentMethod, '');
      expect(result.country, '');
    });

    test('applique les valeurs par défaut lorsque les champs sont absents', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
      });

      expect(result.reference, isNull);
      expect(result.providerTransactionId, isNull);
      expect(result.redirectUrl, isNull);
      expect(result.expiresAt, isNull);
      expect(result.paymentMethod, '');
      expect(result.country, '');
      expect(result.message, isNull);
    });

    test('conserve précisément la date expiration reçue', () {
      final result = PaymentAttemptModel.fromMap({
        'status': 'PENDING',
        'expires_at': '2026-11-25T10:00:00Z',
      });

      expect(
        result.expiresAt,
        DateTime.parse('2026-11-25T10:00:00Z'),
      );
    });
  });
}
