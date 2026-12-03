class TerminalTransactionResult {
  final String transactionId;
  final String status;
  final String? paymentToken;
  final bool alreadyExists;

  const TerminalTransactionResult({
    required this.transactionId,
    required this.status,
    required this.paymentToken,
    required this.alreadyExists,
  });
}
