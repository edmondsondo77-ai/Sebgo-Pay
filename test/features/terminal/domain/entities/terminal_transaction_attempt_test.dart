import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_attempt.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_result.dart';

void main() {
  const attempt = TerminalTransactionAttempt(
    merchantId: 'merchant-123',
    transactionId: 'transaction-456',
    amount: 5000,
    currency: 'XOF',
    actionType: 'share',
    state: TerminalAttemptState.processing,
  );

  group('TerminalTransactionAttempt', () {
    group('matches', () {
      test('reconnaÃ®t une tentative identique', () {
        expect(
          attempt.matches(
            merchantId: 'merchant-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'share',
          ),
          isTrue,
        );
      });

      test('refuse une tentative appartenant Ã  un autre marchand', () {
        expect(
          attempt.matches(
            merchantId: 'merchant-999',
            amount: 5000,
            currency: 'XOF',
            actionType: 'share',
          ),
          isFalse,
        );
      });

      test('refuse une tentative avec un montant diffÃ©rent', () {
        expect(
          attempt.matches(
            merchantId: 'merchant-123',
            amount: 6000,
            currency: 'XOF',
            actionType: 'share',
          ),
          isFalse,
        );
      });

      test('compare Ã©galement le bÃ©nÃ©ficiaire', () {
        const p2pAttempt = TerminalTransactionAttempt(
          merchantId: 'merchant-123',
          transactionId: 'transaction-789',
          amount: 5000,
          currency: 'XOF',
          actionType: 'p2p_transfer',
          recipientPhone: '+22670000000',
          state: TerminalAttemptState.processing,
        );

        expect(
          p2pAttempt.matches(
            merchantId: 'merchant-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'p2p_transfer',
            recipientPhone: '+22670000001',
          ),
          isFalse,
        );
      });
    });

    group('markCompleted', () {
      test('conserve les informations du rÃ©sultat backend', () {
        const result = TerminalTransactionResult(
          transactionId: 'transaction-456',
          status: 'PENDING',
          paymentToken: 'payment-token-123',
          alreadyExists: false,
        );

        final completed = attempt.markCompleted(result);

        expect(completed.state, TerminalAttemptState.completed);
        expect(completed.transactionId, 'transaction-456');
        expect(completed.transactionStatus, 'PENDING');
        expect(completed.paymentToken, 'payment-token-123');
        expect(completed.alreadyExists, isFalse);
      });

      test('conserve alreadyExists lorsque le backend retrouve une transaction',
          () {
        const result = TerminalTransactionResult(
          transactionId: 'transaction-456',
          status: 'PENDING',
          paymentToken: 'payment-token-123',
          alreadyExists: true,
        );

        final completed = attempt.markCompleted(result);

        expect(completed.alreadyExists, isTrue);
      });

      test('refuse un statut vide lors de markCompleted', () {
        const result = TerminalTransactionResult(
          transactionId: 'transaction-456',
          status: '   ',
          paymentToken: null,
          alreadyExists: false,
        );

        expect(
          () => attempt.markCompleted(result),
          throwsArgumentError,
        );
      });
      test('refuse un rÃ©sultat avec un autre identifiant', () {
        const result = TerminalTransactionResult(
          transactionId: 'another-transaction',
          status: 'PENDING',
          paymentToken: null,
          alreadyExists: false,
        );

        expect(
          () => attempt.markCompleted(result),
          throwsArgumentError,
        );
      });
    });

    group('toResult', () {
      test('reconstitue le rÃ©sultat aprÃ¨s confirmation', () {
        const result = TerminalTransactionResult(
          transactionId: 'transaction-456',
          status: 'PENDING',
          paymentToken: 'payment-token-123',
          alreadyExists: true,
        );

        final restored = attempt.markCompleted(result).toResult();

        expect(restored.transactionId, 'transaction-456');
        expect(restored.status, 'PENDING');
        expect(restored.paymentToken, 'payment-token-123');
        expect(restored.alreadyExists, isTrue);
      });

      test('refuse de restituer une tentative en cours', () {
        expect(
          attempt.toResult,
          throwsStateError,
        );
      });

      test('refuse un statut compose uniquement despaces', () {
        const invalidAttempt = TerminalTransactionAttempt(
          merchantId: 'merchant-123',
          transactionId: 'transaction-456',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
          state: TerminalAttemptState.completed,
          transactionStatus: '   ',
        );

        expect(
          invalidAttempt.toResult,
          throwsStateError,
        );
      });
      test('refuse une tentative terminÃ©e sans statut', () {
        const invalidAttempt = TerminalTransactionAttempt(
          merchantId: 'merchant-123',
          transactionId: 'transaction-456',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
          state: TerminalAttemptState.completed,
        );

        expect(
          invalidAttempt.toResult,
          throwsStateError,
        );
      });
    });
  });
}
