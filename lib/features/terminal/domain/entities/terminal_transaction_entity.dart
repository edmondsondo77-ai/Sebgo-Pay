import 'package:uuid/uuid.dart';

class TerminalTransactionEntity {
  static const String actionScanner = 'scanner';
  static const String actionMyQr = 'my_qr';
  static const String actionShare = 'share';
  static const String actionP2p = 'p2p';
  static const String actionP2pTransfer = 'p2p_transfer';

  final String id;
  final double amount;
  final String currency;
  final String actionType;
  final String? recipientPhone;

  TerminalTransactionEntity({
    String? id,
    required this.amount,
    required this.currency,
    required this.actionType,
    this.recipientPhone,
  }) : id = id ?? const Uuid().v4();
}
