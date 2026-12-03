import 'terminal_transaction_result.dart';

enum TerminalAttemptState {
  processing,
  completed,
}

/// ReprÃƒÆ’Ã‚Â©sente une tentative de transaction conservÃƒÆ’Ã‚Â©e localement.
///
/// L'identifiant reste stable pendant toute la durÃƒÆ’Ã‚Â©e de la tentative.
/// Le rÃƒÆ’Ã‚Â©sultat distant est conservÃƒÆ’Ã‚Â© pour permettre de reprendre une
/// opÃƒÆ’Ã‚Â©ration dÃƒÆ’Ã‚Â©jÃƒÆ’Ã‚Â  exÃƒÆ’Ã‚Â©cutÃƒÆ’Ã‚Â©e sans crÃƒÆ’Ã‚Â©er une nouvelle transaction.
class TerminalTransactionAttempt {
  final String merchantId;
  final String transactionId;
  final double amount;
  final String currency;
  final String actionType;
  final String? recipientPhone;
  final TerminalAttemptState state;
  final String? transactionStatus;
  final String? paymentToken;
  final bool alreadyExists;

  const TerminalTransactionAttempt({
    required this.merchantId,
    required this.transactionId,
    required this.amount,
    required this.currency,
    required this.actionType,
    required this.state,
    this.recipientPhone,
    this.transactionStatus,
    this.paymentToken,
    this.alreadyExists = false,
  });

  bool matches({
    required String merchantId,
    required double amount,
    required String currency,
    required String actionType,
    String? recipientPhone,
  }) {
    return this.merchantId == merchantId &&
        this.amount == amount &&
        this.currency == currency &&
        this.actionType == actionType &&
        this.recipientPhone == recipientPhone;
  }

  TerminalTransactionAttempt markCompleted(
    TerminalTransactionResult result,
  ) {
    if (result.status.trim().isEmpty) {
      throw ArgumentError.value(
        result.status,
        'result.status',
        'Le statut de la transaction ne peut pas etre vide.',
      );
    }

    if (result.transactionId != transactionId) {
      throw ArgumentError(
        'Le rÃƒÆ’Ã‚Â©sultat ne correspond pas ÃƒÆ’Ã‚Â  la tentative enregistrÃƒÆ’Ã‚Â©e.',
      );
    }

    return TerminalTransactionAttempt(
      merchantId: merchantId,
      transactionId: transactionId,
      amount: amount,
      currency: currency,
      actionType: actionType,
      recipientPhone: recipientPhone,
      state: TerminalAttemptState.completed,
      transactionStatus: result.status,
      paymentToken: result.paymentToken,
      alreadyExists: result.alreadyExists,
    );
  }

  TerminalTransactionResult toResult() {
    if (state != TerminalAttemptState.completed ||
        transactionStatus == null ||
        transactionStatus!.trim().isEmpty) {
      throw StateError(
        'Cette tentative ne possÃƒÆ’Ã‚Â¨de pas encore de rÃƒÆ’Ã‚Â©sultat confirmÃƒÆ’Ã‚Â©.',
      );
    }

    return TerminalTransactionResult(
      transactionId: transactionId,
      status: transactionStatus!,
      paymentToken: paymentToken,
      alreadyExists: alreadyExists,
    );
  }
}
