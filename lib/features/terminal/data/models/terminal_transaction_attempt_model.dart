import '../../domain/entities/terminal_transaction_attempt.dart';

/// ModÃ¨le de sÃ©rialisation des tentatives Terminal.
///
/// Cette classe appartient Ã  Data : le Domain ne dÃ©pend pas du JSON.
class TerminalTransactionAttemptModel {
  final TerminalTransactionAttempt attempt;

  const TerminalTransactionAttemptModel(this.attempt);

  factory TerminalTransactionAttemptModel.fromEntity(
    TerminalTransactionAttempt entity,
  ) {
    return TerminalTransactionAttemptModel(entity);
  }

  factory TerminalTransactionAttemptModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final merchantId = json['merchantId'];
    final transactionId = json['transactionId'];
    final amount = json['amount'];
    final currency = json['currency'];
    final actionType = json['actionType'];
    final recipientPhone = json['recipientPhone'];
    final state = json['state'];
    final transactionStatus = json['transactionStatus'];
    final paymentToken = json['paymentToken'];
    final alreadyExists = json['alreadyExists'];

    if (merchantId is! String ||
        merchantId.trim().isEmpty ||
        transactionId is! String ||
        transactionId.trim().isEmpty ||
        amount is! num ||
        !amount.isFinite ||
        amount <= 0 ||
        currency is! String ||
        currency.trim().isEmpty ||
        actionType is! String ||
        actionType.trim().isEmpty ||
        state is! String ||
        alreadyExists is! bool) {
      throw const FormatException(
        'Les donnees de la tentative Terminal sont invalides.',
      );
    }

    if ((recipientPhone != null && recipientPhone is! String) ||
        (transactionStatus != null && transactionStatus is! String) ||
        (paymentToken != null && paymentToken is! String)) {
      throw const FormatException(
        'Les champs facultatifs de la tentative sont invalides.',
      );
    }

    final parsedState = TerminalAttemptState.values
        .where((value) => value.name == state.trim())
        .firstOrNull;

    if (parsedState == null) {
      throw const FormatException(
        'Etat de tentative Terminal inconnu.',
      );
    }

    if (parsedState == TerminalAttemptState.completed &&
        (transactionStatus is! String || transactionStatus.trim().isEmpty)) {
      throw const FormatException(
        'Une tentative completed doit posseder un statut.',
      );
    }

    return TerminalTransactionAttemptModel(
      TerminalTransactionAttempt(
        merchantId: merchantId.trim(),
        transactionId: transactionId.trim(),
        amount: amount.toDouble(),
        currency: currency.trim(),
        actionType: actionType.trim(),
        recipientPhone: (recipientPhone as String?)?.trim(),
        state: parsedState,
        transactionStatus: (transactionStatus as String?)?.trim(),
        paymentToken: (paymentToken as String?)?.trim(),
        alreadyExists: alreadyExists,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'merchantId': attempt.merchantId,
      'transactionId': attempt.transactionId,
      'amount': attempt.amount,
      'currency': attempt.currency,
      'actionType': attempt.actionType,
      'recipientPhone': attempt.recipientPhone,
      'state': attempt.state.name,
      'transactionStatus': attempt.transactionStatus,
      'paymentToken': attempt.paymentToken,
      'alreadyExists': attempt.alreadyExists,
    };
  }

  TerminalTransactionAttempt toEntity() => attempt;
}
