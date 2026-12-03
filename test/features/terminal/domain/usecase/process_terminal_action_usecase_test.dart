import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_attempt.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_entity.dart';
import 'package:sebgo_pay/features/terminal/domain/entities/terminal_transaction_result.dart';
import 'package:sebgo_pay/features/terminal/domain/repositories/terminal_attempt_repository.dart';
import 'package:sebgo_pay/features/terminal/domain/repositories/terminal_repository.dart';
import 'package:sebgo_pay/features/terminal/domain/usecase/process_terminal_action_usecase.dart';

class FakeTerminalRepository implements TerminalRepository {
  TerminalTransactionEntity? receivedTransaction;
  bool shouldThrow = false;
  int callCount = 0;
  final List<String> receivedTransactionIds = [];
  Completer<void>? executionStarted;
  Completer<void>? executionGate;

  @override
  Future<TerminalTransactionResult> executeTerminalAction(
    TerminalTransactionEntity transaction,
  ) async {
    callCount++;
    receivedTransactionIds.add(transaction.id);

    final started = executionStarted;
    if (started != null && !started.isCompleted) {
      started.complete();
    }

    final gate = executionGate;
    if (gate != null) {
      await gate.future;
    }

    if (shouldThrow) {
      throw const ServerException(
        'Erreur de test.',
        code: 'TEST_SERVER_ERROR',
      );
    }

    receivedTransaction = transaction;

    // Simule la rÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ponse du backend :
    // le jeton est crÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â© cÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â´tÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â© serveur pour une opÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ration SHARE.
    return TerminalTransactionResult(
      transactionId: transaction.id,
      status: 'PENDING',
      paymentToken:
          transaction.actionType == TerminalTransactionEntity.actionShare
              ? 'test-payment-token'
              : null,
      alreadyExists: false,
    );
  }
}

class FakeTerminalAttemptRepository implements TerminalAttemptRepository {
  TerminalTransactionAttempt? attempt;
  int saveCount = 0;
  int clearCount = 0;

  @override
  Future<TerminalTransactionAttempt?> getAttempt(String merchantId) async {
    if (attempt != null && attempt!.merchantId != merchantId) {
      return null;
    }
    return attempt;
  }

  int? failOnSaveNumber;

  @override
  Future<void> saveAttempt(TerminalTransactionAttempt value) async {
    saveCount++;

    if (saveCount == failOnSaveNumber) {
      throw const StorageException(
        'Erreur de sauvegarde simulÃƒÆ’Ã‚Â©e.',
        code: 'TEST_STORAGE_ERROR',
      );
    }

    attempt = value;
  }

  @override
  Future<void> clearAttempt(String merchantId) async {
    clearCount++;
    attempt = null;
  }
}

void main() {
  late FakeTerminalRepository repository;
  late FakeTerminalAttemptRepository attemptRepository;
  late ProcessTerminalActionUsecase usecase;

  setUp(() {
    repository = FakeTerminalRepository();
    attemptRepository = FakeTerminalAttemptRepository();
    usecase = ProcessTerminalActionUsecase(
      repository: repository,
      attemptRepository: attemptRepository,
    );
  });

  group('ProcessTerminalActionUsecase', () {
    group('Validation du montant', () {
      test('refuse un montant nul', () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 0,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(repository.callCount, 0);
      });

      test(
          'refuse un montant nÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©gatif',
          () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: -100,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(repository.callCount, 0);
      });

      test(
          'refuse un montant supÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©rieur ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â  la limite',
          () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 1000000001,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(repository.callCount, 0);
      });

      test(
          'accepte exactement le montant maximal autorisÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©',
          () async {
        final result = await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 1000000000,
          currency: 'XOF',
          actionType: 'p2p_transfer',
          recipientPhone: '+22670000000',
        );

        expect(repository.callCount, 1);
        expect(repository.receivedTransaction?.amount, 1000000000);
        expect(result.transactionId, isNotEmpty);
        expect(result.status, 'PENDING');
        expect(result.paymentToken, isNull);
      });

      test('refuse un montant NaN', () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: double.nan,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(repository.callCount, 0);
      });

      test('refuse un montant infini', () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: double.infinity,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(repository.callCount, 0);
      });
    });

    group('Validation de la devise', () {
      test('accepte et normalise la devise', () async {
        await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 1000,
          currency: ' xof ',
          actionType: 'share',
        );

        expect(
          repository.receivedTransaction?.currency,
          'XOF',
        );
      });

      test('refuse une devise invalide', () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 1000,
            currency: 'EURO',
            actionType: 'share',
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(repository.callCount, 0);
      });
    });

    group('Validation des actions', () {
      test('refuse une action inconnue', () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 1000,
            currency: 'XOF',
            actionType: 'unknown',
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(repository.callCount, 0);
      });

      test(
          'normalise le type dÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã¢â‚¬Â¦Ãƒâ€šÃ‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã¢â‚¬Â¦Ãƒâ€šÃ‚Â¾ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢action',
          () async {
        await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 1000,
          currency: 'XOF',
          actionType: ' SHARE ',
        );

        expect(
          repository.receivedTransaction?.actionType,
          TerminalTransactionEntity.actionShare,
        );
      });
    });

    group('Partage de facture', () {
      test(
          'rÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©cupÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¨re le jeton retournÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â© par le backend',
          () async {
        final result = await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        expect(result.transactionId, isNotEmpty);
        expect(result.status, 'PENDING');
        expect(result.paymentToken, 'test-payment-token');
        expect(result.alreadyExists, isFalse);

        expect(
          repository.receivedTransaction?.amount,
          5000,
        );
        expect(repository.callCount, 1);
      });

      test(
          'ne gÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©nÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¨re pas lui-mÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Âªme le jeton de paiement',
          () async {
        final result = await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        // Le rÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©sultat provient du repository, qui reprÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©sente ici
        // la rÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ponse du backend.
        expect(result.paymentToken, 'test-payment-token');
        expect(
          repository.receivedTransaction?.id,
          result.transactionId,
        );
      });
    });

    group('Transfert P2P', () {
      test(
          'refuse un transfert sans bÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©nÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ficiaire',
          () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'p2p_transfer',
          ),
          throwsA(isA<ValidationException>()),
        );

        expect(repository.callCount, 0);
      });

      test(
          'refuse un numÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ro bÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©nÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ficiaire mal formÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©',
          () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'p2p_transfer',
            recipientPhone: 'ABC123',
          ),
          throwsA(
            isA<ValidationException>().having(
              (error) => error.code,
              'code',
              'INVALID_RECIPIENT_PHONE',
            ),
          ),
        );

        expect(repository.callCount, 0);
      });

      test(
          'enregistre un transfert avec un numÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ro valide',
          () async {
        final result = await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'p2p_transfer',
          recipientPhone: '+22670000000',
        );

        expect(result, isA<TerminalTransactionResult>());
        expect(result.transactionId, isNotEmpty);
        expect(result.status, 'PENDING');
        expect(result.paymentToken, isNull);

        expect(
          repository.receivedTransaction?.recipientPhone,
          '+22670000000',
        );
      });

      test(
          'accepte ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©galement lÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã¢â‚¬Â¦Ãƒâ€šÃ‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã¢â‚¬Â¦Ãƒâ€šÃ‚Â¾ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢action P2P et normalise le bÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©nÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ficiaire',
          () async {
        await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'p2p',
          recipientPhone: ' +22670000000 ',
        );

        expect(
          repository.receivedTransaction?.actionType,
          TerminalTransactionEntity.actionP2p,
        );

        expect(
          repository.receivedTransaction?.recipientPhone,
          '+22670000000',
        );
      });

      test(
          'ne reÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â§oit aucun jeton de paiement pour un transfert P2P',
          () async {
        final result = await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'p2p_transfer',
          recipientPhone: '+22670000000',
        );

        expect(result.paymentToken, isNull);
        expect(
          repository.receivedTransaction?.recipientPhone,
          '+22670000000',
        );
      });

      test(
          'refuse un bÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©nÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ficiaire pour une action non P2P',
          () async {
        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'share',
            recipientPhone: '+22670000000',
          ),
          throwsA(
            isA<ValidationException>().having(
              (error) => error.code,
              'code',
              'RECIPIENT_NOT_ALLOWED',
            ),
          ),
        );

        expect(repository.callCount, 0);
      });
    });

    group('Gestion des erreurs', () {
      test('propage les erreurs du repository', () async {
        repository.shouldThrow = true;

        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(isA<ServerException>()),
        );

        expect(repository.callCount, 1);
      });
    });
    group('Concurrence des operations', () {
      test('deux appels identiques simultanes declenchent une seule requete',
          () async {
        repository.executionStarted = Completer<void>();
        repository.executionGate = Completer<void>();

        final firstFuture = usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        await repository.executionStarted!.future;

        final secondFuture = usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        await Future<void>.delayed(Duration.zero);

        expect(repository.callCount, 1);

        repository.executionGate!.complete();

        final results = await Future.wait([
          firstFuture,
          secondFuture,
        ]);

        expect(repository.callCount, 1);
        expect(results[0].transactionId, results[1].transactionId);
        expect(results[0].paymentToken, results[1].paymentToken);
        expect(attemptRepository.saveCount, 2);
      });

      test('une operation differente attend la fin de la premiere', () async {
        repository.executionStarted = Completer<void>();
        repository.executionGate = Completer<void>();

        final firstFuture = usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        await repository.executionStarted!.future;

        final secondFuture = usecase.call(
          merchantId: 'merchant-test-123',
          amount: 8000,
          currency: 'XOF',
          actionType: 'share',
        );

        await Future<void>.delayed(Duration.zero);

        expect(repository.callCount, 1);

        repository.executionGate!.complete();

        await firstFuture;

        await expectLater(
          secondFuture,
          throwsA(
            isA<BusinessException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_ATTEMPT_PENDING',
            ),
          ),
        );

        expect(repository.callCount, 1);
      });

      test('deux marchands differents peuvent traiter simultanement', () async {
        repository.executionStarted = Completer<void>();
        repository.executionGate = Completer<void>();

        final firstFuture = usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        await repository.executionStarted!.future;

        final secondFuture = usecase.call(
          merchantId: 'merchant-test-456',
          amount: 8000,
          currency: 'XOF',
          actionType: 'share',
        );

        await Future<void>.delayed(Duration.zero);

        expect(repository.callCount, 2);

        repository.executionGate!.complete();

        final results = await Future.wait([
          firstFuture,
          secondFuture,
        ]);

        expect(repository.callCount, 2);
        expect(results[0].transactionId, isNot(results[1].transactionId));
      });
    });
    group('Concurrence de la resolution', () {
      test('resolveAttempt attend la fin de la transaction en cours', () async {
        repository.executionStarted = Completer<void>();
        repository.executionGate = Completer<void>();

        final transactionFuture = usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        await repository.executionStarted!.future;

        final transactionId = attemptRepository.attempt!.transactionId;

        final resolveFuture = usecase.resolveAttempt(
          merchantId: 'merchant-test-123',
          transactionId: transactionId,
        );

        await Future<void>.delayed(Duration.zero);

        expect(attemptRepository.clearCount, 0);
        expect(
          attemptRepository.attempt!.state,
          TerminalAttemptState.processing,
        );

        repository.executionGate!.complete();

        await transactionFuture;
        await resolveFuture;

        expect(attemptRepository.clearCount, 1);
        expect(attemptRepository.attempt, isNull);
        expect(repository.callCount, 1);
      });
    });
    group('Idempotence et reprise des tentatives', () {
      test(
          'conserve la tentative aprÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¨s une erreur rÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©seau',
          () async {
        repository.shouldThrow = true;

        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(isA<ServerException>()),
        );

        final attempt = attemptRepository.attempt;

        expect(attempt, isNotNull);
        expect(attempt!.state, TerminalAttemptState.processing);
        expect(attempt.transactionId, isNotEmpty);
        expect(attemptRepository.saveCount, 1);
        expect(repository.callCount, 1);
      });

      test(
          'rÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©utilise le mÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Âªme UUID aprÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¨s une erreur rÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©seau',
          () async {
        repository.shouldThrow = true;

        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(isA<ServerException>()),
        );

        final originalId = attemptRepository.attempt!.transactionId;
        repository.shouldThrow = false;

        final result = await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        expect(repository.callCount, 2);
        expect(repository.receivedTransactionIds, [originalId, originalId]);
        expect(result.transactionId, originalId);
        expect(result.paymentToken, 'test-payment-token');
        expect(
          attemptRepository.attempt!.state,
          TerminalAttemptState.completed,
        );
      });

      test(
          'restitue une tentative terminÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©e sans nouvel appel rÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©seau',
          () async {
        final firstResult = await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        final secondResult = await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        expect(repository.callCount, 1);
        expect(secondResult.transactionId, firstResult.transactionId);
        expect(secondResult.paymentToken, firstResult.paymentToken);
        expect(secondResult.status, firstResult.status);
        expect(secondResult.alreadyExists, firstResult.alreadyExists);
      });

      test(
          'bloque une opÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©ration diffÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©rente si une tentative est non rÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â©solue',
          () async {
        await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 8000,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(
            isA<BusinessException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_ATTEMPT_PENDING',
            ),
          ),
        );

        expect(repository.callCount, 1);
      });
    });
    group('RÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©solution des tentatives', () {
      test('supprime une tentative terminÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©e avec le bon UUID',
          () async {
        final result = await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        await usecase.resolveAttempt(
          merchantId: 'merchant-test-123',
          transactionId: result.transactionId,
        );

        expect(attemptRepository.attempt, isNull);
        expect(attemptRepository.clearCount, 1);
      });

      test('conserve la tentative si l UUID ne correspond pas', () async {
        await usecase.call(
          merchantId: 'merchant-test-123',
          amount: 5000,
          currency: 'XOF',
          actionType: 'share',
        );

        final originalAttempt = attemptRepository.attempt;

        await expectLater(
          usecase.resolveAttempt(
            merchantId: 'merchant-test-123',
            transactionId: 'wrong-transaction-id',
          ),
          throwsA(
            isA<BusinessException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_ATTEMPT_MISMATCH',
            ),
          ),
        );

        expect(attemptRepository.attempt, same(originalAttempt));
        expect(attemptRepository.clearCount, 0);
      });

      test('refuse de supprimer une tentative encore en traitement', () async {
        repository.shouldThrow = true;

        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(isA<ServerException>()),
        );

        final originalAttempt = attemptRepository.attempt!;

        await expectLater(
          usecase.resolveAttempt(
            merchantId: 'merchant-test-123',
            transactionId: originalAttempt.transactionId,
          ),
          throwsA(
            isA<BusinessException>().having(
              (error) => error.code,
              'code',
              'TERMINAL_ATTEMPT_NOT_COMPLETED',
            ),
          ),
        );

        expect(attemptRepository.attempt, same(originalAttempt));
        expect(attemptRepository.clearCount, 0);
      });

      test('ne fait rien lorsqu aucune tentative existe', () async {
        await usecase.resolveAttempt(
          merchantId: 'merchant-test-123',
          transactionId: 'unknown-transaction-id',
        );

        expect(attemptRepository.attempt, isNull);
        expect(attemptRepository.clearCount, 0);
      });
    });
    group('SÃƒÆ’Ã‚Â©curitÃƒÆ’Ã‚Â© de la persistance', () {
      test(
          'ne contacte pas le serveur si la premiÃƒÆ’Ã‚Â¨re sauvegarde ÃƒÆ’Ã‚Â©choue',
          () async {
        attemptRepository.failOnSaveNumber = 1;

        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(
            isA<StorageException>().having(
              (error) => error.code,
              'code',
              'TEST_STORAGE_ERROR',
            ),
          ),
        );

        expect(attemptRepository.saveCount, 1);
        expect(attemptRepository.attempt, isNull);
        expect(repository.callCount, 0);
      });

      test(
          'conserve la tentative processing si la sauvegarde du rÃƒÆ’Ã‚Â©sultat ÃƒÆ’Ã‚Â©choue',
          () async {
        attemptRepository.failOnSaveNumber = 2;

        await expectLater(
          usecase.call(
            merchantId: 'merchant-test-123',
            amount: 5000,
            currency: 'XOF',
            actionType: 'share',
          ),
          throwsA(
            isA<StorageException>().having(
              (error) => error.code,
              'code',
              'TEST_STORAGE_ERROR',
            ),
          ),
        );

        expect(repository.callCount, 1);
        expect(repository.receivedTransaction, isNotNull);
        expect(attemptRepository.saveCount, 2);

        final attempt = attemptRepository.attempt;

        expect(attempt, isNotNull);
        expect(attempt!.state, TerminalAttemptState.processing);
        expect(
          attempt.transactionId,
          repository.receivedTransaction!.id,
        );
      });
    });
  });
}
