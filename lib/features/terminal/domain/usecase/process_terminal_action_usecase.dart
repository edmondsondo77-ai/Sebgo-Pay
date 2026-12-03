import 'dart:async';

import 'package:sebgo_pay/core/errors/app_exception.dart';

import '../entities/terminal_transaction_attempt.dart';
import '../entities/terminal_transaction_entity.dart';
import '../entities/terminal_transaction_result.dart';
import '../repositories/terminal_attempt_repository.dart';
import '../repositories/terminal_repository.dart';

class ProcessTerminalActionUsecase {
  final TerminalRepository repository;
  final TerminalAttemptRepository attemptRepository;

  ProcessTerminalActionUsecase({
    required this.repository,
    required this.attemptRepository,
  });

  static const Set<String> _supportedActionTypes = {
    'share',
    'p2p',
    'p2p_transfer',
  };

  static const double _maximumAmount = 1000000000;

  /// File d'attente indépendante pour chaque marchand.
  ///
  /// Les appels concurrents concernant un même marchand sont exécutés
  /// séquentiellement. Les autres marchands restent indépendants.
  final Map<String, Future<void>> _merchantLocks = {};

  Future<T> _withMerchantLock<T>(
    String merchantId,
    Future<T> Function() action,
  ) async {
    final previousLock = _merchantLocks[merchantId] ?? Future<void>.value();

    final releaseLock = Completer<void>();
    final currentLock = releaseLock.future;

    _merchantLocks[merchantId] = currentLock;

    await previousLock;

    try {
      return await action();
    } finally {
      releaseLock.complete();

      if (identical(_merchantLocks[merchantId], currentLock)) {
        _merchantLocks.remove(merchantId);
      }
    }
  }

  Future<TerminalTransactionResult> call({
    required String merchantId,
    required double amount,
    required String currency,
    required String actionType,
    String? recipientPhone,
    String? transactionId,
  }) async {
    final normalizedMerchantId = merchantId.trim();

    _validateMerchantId(normalizedMerchantId);
    _validateAmount(amount);

    final normalizedCurrency = currency.trim().toUpperCase();
    _validateCurrency(normalizedCurrency);

    final normalizedActionType = actionType.trim().toLowerCase();
    _validateActionType(normalizedActionType);

    final isP2p =
        normalizedActionType == 'p2p' || normalizedActionType == 'p2p_transfer';

    final normalizedRecipientPhone = recipientPhone?.trim();

    if (isP2p) {
      _validateRecipientPhone(normalizedRecipientPhone);
    } else if (normalizedRecipientPhone != null &&
        normalizedRecipientPhone.isNotEmpty) {
      throw const ValidationException(
        'Un numéro bénéficiaire est interdit pour cette opération.',
        code: 'RECIPIENT_NOT_ALLOWED',
      );
    }

    return _withMerchantLock(
      normalizedMerchantId,
      () async {
        final existingAttempt =
            await attemptRepository.getAttempt(normalizedMerchantId);

        if (existingAttempt != null) {
          final matches = existingAttempt.matches(
            merchantId: normalizedMerchantId,
            amount: amount,
            currency: normalizedCurrency,
            actionType: normalizedActionType,
            recipientPhone: isP2p ? normalizedRecipientPhone : null,
          );

          if (!matches) {
            throw const BusinessException(
              'Une opération précédente doit être résolue avant '
              'de commencer une nouvelle transaction.',
              code: 'TERMINAL_ATTEMPT_PENDING',
            );
          }

          if (existingAttempt.state == TerminalAttemptState.completed) {
            return existingAttempt.toResult();
          }

          return _executeExistingAttempt(existingAttempt);
        }

        final transaction = TerminalTransactionEntity(
          id: transactionId,
          amount: amount,
          currency: normalizedCurrency,
          actionType: normalizedActionType,
          recipientPhone: isP2p ? normalizedRecipientPhone : null,
        );

        final attempt = TerminalTransactionAttempt(
          merchantId: normalizedMerchantId,
          transactionId: transaction.id,
          amount: amount,
          currency: normalizedCurrency,
          actionType: normalizedActionType,
          recipientPhone: isP2p ? normalizedRecipientPhone : null,
          state: TerminalAttemptState.processing,
        );

        // La sauvegarde doit réussir avant tout appel réseau.
        await attemptRepository.saveAttempt(attempt);

        return _executeExistingAttempt(attempt);
      },
    );
  }

  Future<TerminalTransactionResult> _executeExistingAttempt(
    TerminalTransactionAttempt attempt,
  ) async {
    final transaction = TerminalTransactionEntity(
      id: attempt.transactionId,
      amount: attempt.amount,
      currency: attempt.currency,
      actionType: attempt.actionType,
      recipientPhone: attempt.recipientPhone,
    );

    // Toute erreur distante conserve la tentative et son UUID.
    // Une reprise utilisera ainsi la même clé d'idempotence.
    final result = await repository.executeTerminalAction(transaction);

    final completedAttempt = attempt.markCompleted(result);

    // Le résultat doit être conservé avant d'être remis à l'interface.
    await attemptRepository.saveAttempt(completedAttempt);

    return result;
  }

  /// Supprime une tentative terminée après sa prise en charge
  /// effective par le contrôleur.
  Future<void> resolveAttempt({
    required String merchantId,
    required String transactionId,
  }) async {
    final normalizedMerchantId = merchantId.trim();

    _validateMerchantId(normalizedMerchantId);

    await _withMerchantLock(
      normalizedMerchantId,
      () async {
        final attempt =
            await attemptRepository.getAttempt(normalizedMerchantId);

        if (attempt == null) return;

        if (attempt.transactionId != transactionId) {
          throw const BusinessException(
            'La tentative à résoudre ne correspond pas à la transaction.',
            code: 'TERMINAL_ATTEMPT_MISMATCH',
          );
        }

        if (attempt.state != TerminalAttemptState.completed) {
          throw const BusinessException(
            'Impossible de supprimer une opération dont le résultat '
            'n’est pas encore confirmé.',
            code: 'TERMINAL_ATTEMPT_NOT_COMPLETED',
          );
        }

        await attemptRepository.clearAttempt(normalizedMerchantId);
      },
    );
  }

  void _validateMerchantId(String merchantId) {
    if (merchantId.isEmpty) {
      throw const ValidationException(
        'Identifiant marchand invalide.',
        code: 'INVALID_MERCHANT_ID',
      );
    }
  }

  void _validateAmount(double amount) {
    if (!amount.isFinite || amount <= 0 || amount > _maximumAmount) {
      throw const ValidationException(
        'Le montant de la transaction est invalide.',
        code: 'INVALID_AMOUNT',
      );
    }
  }

  void _validateCurrency(String currency) {
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
      throw const ValidationException(
        'La devise doit comporter trois lettres.',
        code: 'INVALID_CURRENCY',
      );
    }
  }

  void _validateActionType(String actionType) {
    if (!_supportedActionTypes.contains(actionType)) {
      throw const ValidationException(
        'Ce type d’opération n’est pas autorisé.',
        code: 'INVALID_ACTION_TYPE',
      );
    }
  }

  void _validateRecipientPhone(String? phone) {
    if (phone == null || !RegExp(r'^\+?[0-9]{6,19}$').hasMatch(phone)) {
      throw const ValidationException(
        'Le numéro du bénéficiaire est invalide.',
        code: 'INVALID_RECIPIENT_PHONE',
      );
    }
  }
}
