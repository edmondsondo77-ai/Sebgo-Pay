import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/data/models/terminal_transaction_attempt_model.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_attempt.dart';

void main() {
  const attempt = TerminalTransactionAttempt(
    merchantId: 'merchant-123',
    transactionId: 'transaction-456',
    amount: 5000,
    currency: 'XOF',
    actionType: 'share',
    state: TerminalAttemptState.completed,
    transactionStatus: 'PENDING',
    paymentToken: 'payment-token-123',
    alreadyExists: true,
  );

  group('TerminalTransactionAttemptModel', () {
    test('convertit une entitÃ© en modÃ¨le', () {
      final model = TerminalTransactionAttemptModel.fromEntity(attempt);

      expect(model.attempt, same(attempt));
    });

    test('sÃ©rialise tous les champs en JSON', () {
      final json = TerminalTransactionAttemptModel.fromEntity(
        attempt,
      ).toJson();

      expect(json['merchantId'], 'merchant-123');
      expect(json['transactionId'], 'transaction-456');
      expect(json['amount'], 5000);
      expect(json['currency'], 'XOF');
      expect(json['actionType'], 'share');
      expect(json['state'], 'completed');
      expect(json['transactionStatus'], 'PENDING');
      expect(json['paymentToken'], 'payment-token-123');
      expect(json['alreadyExists'], isTrue);
    });

    test('reconstruit correctement une entitÃ© depuis JSON', () {
      final json = TerminalTransactionAttemptModel.fromEntity(
        attempt,
      ).toJson();

      final restored =
          TerminalTransactionAttemptModel.fromJson(json).toEntity();

      expect(restored.merchantId, attempt.merchantId);
      expect(restored.transactionId, attempt.transactionId);
      expect(restored.amount, attempt.amount);
      expect(restored.currency, attempt.currency);
      expect(restored.actionType, attempt.actionType);
      expect(restored.state, attempt.state);
      expect(restored.transactionStatus, attempt.transactionStatus);
      expect(restored.paymentToken, attempt.paymentToken);
      expect(restored.alreadyExists, isTrue);
    });

    test('accepte les champs facultatifs absents', () {
      final model = TerminalTransactionAttemptModel.fromJson({
        'merchantId': 'merchant-123',
        'transactionId': 'transaction-456',
        'amount': 5000,
        'currency': 'XOF',
        'actionType': 'p2p_transfer',
        'state': 'processing',
        'alreadyExists': false,
      });

      expect(model.attempt.recipientPhone, isNull);
      expect(model.attempt.transactionStatus, isNull);
      expect(model.attempt.paymentToken, isNull);
    });

    test('accepte un montant numÃ©rique entier', () {
      final model = TerminalTransactionAttemptModel.fromJson({
        'merchantId': 'merchant-123',
        'transactionId': 'transaction-456',
        'amount': 5000,
        'currency': 'XOF',
        'actionType': 'share',
        'state': 'processing',
        'alreadyExists': false,
      });

      expect(model.attempt.amount, 5000.0);
    });

    test('refuse un identifiant marchand absent', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'transactionId': 'transaction-456',
          'amount': 5000,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'processing',
          'alreadyExists': false,
        }),
        throwsFormatException,
      );
    });

    test('refuse un montant non numÃ©rique', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'merchantId': 'merchant-123',
          'transactionId': 'transaction-456',
          'amount': '5000',
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'processing',
          'alreadyExists': false,
        }),
        throwsFormatException,
      );
    });

    test('refuse un montant non fini', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'merchantId': 'merchant-123',
          'transactionId': 'transaction-456',
          'amount': double.infinity,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'processing',
          'alreadyExists': false,
        }),
        throwsFormatException,
      );
    });

    test('refuse un Ã©tat inconnu', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'merchantId': 'merchant-123',
          'transactionId': 'transaction-456',
          'amount': 5000,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'unknown',
          'alreadyExists': false,
        }),
        throwsFormatException,
      );
    });

    test('refuse un indicateur alreadyExists incorrect', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'merchantId': 'merchant-123',
          'transactionId': 'transaction-456',
          'amount': 5000,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'processing',
          'alreadyExists': 'true',
        }),
        throwsFormatException,
      );
    });

    test('refuse un montant negatif', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'merchantId': 'merchant-123',
          'transactionId': 'transaction-456',
          'amount': -5000,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'processing',
          'alreadyExists': false,
        }),
        throwsFormatException,
      );
    });

    test('refuse un montant nul', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'merchantId': 'merchant-123',
          'transactionId': 'transaction-456',
          'amount': 0,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'processing',
          'alreadyExists': false,
        }),
        throwsFormatException,
      );
    });

    test('refuse un identifiant marchand vide', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'merchantId': '   ',
          'transactionId': 'transaction-456',
          'amount': 5000,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'processing',
          'alreadyExists': false,
        }),
        throwsFormatException,
      );
    });

    test('refuse un statut absent pour une tentative completed', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'merchantId': 'merchant-123',
          'transactionId': 'transaction-456',
          'amount': 5000,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'completed',
          'alreadyExists': false,
        }),
        throwsFormatException,
      );
    });
    test('refuse un jeton de paiement de type incorrect', () {
      expect(
        () => TerminalTransactionAttemptModel.fromJson({
          'merchantId': 'merchant-123',
          'transactionId': 'transaction-456',
          'amount': 5000,
          'currency': 'XOF',
          'actionType': 'share',
          'state': 'completed',
          'paymentToken': 123,
          'transactionStatus': 'PENDING',
          'alreadyExists': false,
        }),
        throwsFormatException,
      );
    });
  });
}
