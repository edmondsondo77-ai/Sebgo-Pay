import '../../domain/entities/terminal_transaction_entity.dart';
import '../../domain/entities/terminal_transaction_result.dart';

class TerminalTransactionModel {
  final String id;
  final double amount;
  final String currency;
  final String actionType;
  final String? recipientPhone;

  const TerminalTransactionModel({
    required this.id,
    required this.amount,
    required this.currency,
    required this.actionType,
    this.recipientPhone,
  });

  factory TerminalTransactionModel.fromEntity(
    TerminalTransactionEntity entity,
  ) {
    return TerminalTransactionModel(
      id: entity.id,
      amount: entity.amount,
      currency: entity.currency,
      actionType: entity.actionType,
      recipientPhone: entity.recipientPhone,
    );
  }

  Map<String, dynamic> toFunctionPayload() {
    return {
      'p_id': id,
      'p_amount': amount,
      'p_currency': currency,
      'p_action_type': actionType,
      'p_recipient_phone': recipientPhone,
    };
  }

  static TerminalTransactionResult fromFunctionResponse(
    Map<String, dynamic> response,
  ) {
    final transactionId = response['transaction_id'];
    final status = response['status'];
    final alreadyExists = response['already_exists'];
    final paymentToken = response['payment_token'];

    if (transactionId is! String || transactionId.trim().isEmpty) {
      throw const FormatException(
        'Identifiant de transaction absent ou invalide.',
      );
    }

    if (status is! String || status.trim().isEmpty) {
      throw const FormatException(
        'Statut de transaction absent ou invalide.',
      );
    }

    if (alreadyExists is! bool) {
      throw const FormatException(
        'Indicateur already_exists absent ou invalide.',
      );
    }

    if (paymentToken != null && paymentToken is! String) {
      throw const FormatException(
        'Jeton de paiement invalide.',
      );
    }

    return TerminalTransactionResult(
      transactionId: transactionId.trim(),
      status: status.trim(),
      paymentToken: paymentToken as String?,
      alreadyExists: alreadyExists,
    );
  }
}
