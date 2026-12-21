class QrPaymentInvoice {
  final String transactionId;
  final String escrowId;
  final String paymentToken;
  final String merchantId;
  final int amount;
  final String currency;
  final String status;
  final bool alreadyExists;

  const QrPaymentInvoice({
    required this.transactionId,
    required this.escrowId,
    required this.paymentToken,
    required this.merchantId,
    required this.amount,
    required this.currency,
    required this.status,
    required this.alreadyExists,
  });

  bool get isPending => status.toUpperCase() == 'PENDING';
}
