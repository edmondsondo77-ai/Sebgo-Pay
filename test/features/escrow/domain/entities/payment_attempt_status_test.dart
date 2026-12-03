import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/features/escrow/domain/entities/payment_attempt_status.dart';

void main() {
  group('PaymentAttemptStatus.fromValue', () {
    test('convertit CREATING correctement', () {
      expect(
        PaymentAttemptStatus.fromValue('CREATING'),
        PaymentAttemptStatus.creating,
      );
    });

    test('convertit PENDING correctement', () {
      expect(
        PaymentAttemptStatus.fromValue('PENDING'),
        PaymentAttemptStatus.pending,
      );
    });

    test('convertit SUCCESS en succeeded', () {
      expect(
        PaymentAttemptStatus.fromValue('SUCCESS'),
        PaymentAttemptStatus.succeeded,
      );
    });

    test('accepte SUCCEEDED pour la compatibilité', () {
      expect(
        PaymentAttemptStatus.fromValue('SUCCEEDED'),
        PaymentAttemptStatus.succeeded,
      );
    });

    test('convertit FAILED correctement', () {
      expect(
        PaymentAttemptStatus.fromValue('FAILED'),
        PaymentAttemptStatus.failed,
      );
    });

    test('convertit EXPIRED correctement', () {
      expect(
        PaymentAttemptStatus.fromValue('EXPIRED'),
        PaymentAttemptStatus.expired,
      );
    });

    test('ignore les espaces et la casse', () {
      expect(
        PaymentAttemptStatus.fromValue('  pending  '),
        PaymentAttemptStatus.pending,
      );

      expect(
        PaymentAttemptStatus.fromValue(' success '),
        PaymentAttemptStatus.succeeded,
      );
    });

    test('retourne unknown pour une valeur inconnue', () {
      expect(
        PaymentAttemptStatus.fromValue('UNKNOWN_PROVIDER_STATUS'),
        PaymentAttemptStatus.unknown,
      );
    });

    test('retourne unknown pour une chaîne vide', () {
      expect(
        PaymentAttemptStatus.fromValue(''),
        PaymentAttemptStatus.unknown,
      );
    });

    test('retourne unknown pour une valeur null', () {
      expect(
        PaymentAttemptStatus.fromValue(null),
        PaymentAttemptStatus.unknown,
      );
    });
  });

  group('PaymentAttemptStatus.databaseValue', () {
    test('convertit tous les statuts en majuscules', () {
      expect(PaymentAttemptStatus.creating.databaseValue, 'CREATING');
      expect(PaymentAttemptStatus.pending.databaseValue, 'PENDING');
      expect(PaymentAttemptStatus.succeeded.databaseValue, 'SUCCEEDED');
      expect(PaymentAttemptStatus.failed.databaseValue, 'FAILED');
      expect(PaymentAttemptStatus.expired.databaseValue, 'EXPIRED');
      expect(PaymentAttemptStatus.unknown.databaseValue, 'UNKNOWN');
    });
  });

  group('PaymentAttemptStatus.isFinal', () {
    test('considère succeeded comme un état final', () {
      expect(PaymentAttemptStatus.succeeded.isFinal, isTrue);
    });

    test('considère failed comme un état final', () {
      expect(PaymentAttemptStatus.failed.isFinal, isTrue);
    });

    test('considère expired comme un état final', () {
      expect(PaymentAttemptStatus.expired.isFinal, isTrue);
    });

    test('ne considère pas creating comme un état final', () {
      expect(PaymentAttemptStatus.creating.isFinal, isFalse);
    });

    test('ne considère pas pending comme un état final', () {
      expect(PaymentAttemptStatus.pending.isFinal, isFalse);
    });

    test('ne considère pas unknown comme un état final', () {
      expect(PaymentAttemptStatus.unknown.isFinal, isFalse);
    });
  });
}
