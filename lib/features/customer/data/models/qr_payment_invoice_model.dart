import '../../domain/entities/qr_payment_invoice.dart';

class QrPaymentInvoiceModel extends QrPaymentInvoice {
  const QrPaymentInvoiceModel({
    required super.transactionId,
    required super.escrowId,
    required super.paymentToken,
    required super.merchantId,
    required super.amount,
    required super.currency,
    required super.status,
    required super.alreadyExists,
  });

  factory QrPaymentInvoiceModel.fromMap(Map<String, dynamic> map) {
    String requiredString(String key) {
      final value = map[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Champ de facture invalide : $key');
      }
      return value.trim();
    }

    final rawAmount = map['amount'];
    final amount = rawAmount is int
        ? rawAmount
        : rawAmount is num && rawAmount == rawAmount.roundToDouble()
            ? rawAmount.toInt()
            : null;

    if (amount == null || amount <= 0) {
      throw const FormatException('Montant de facture invalide.');
    }

    final currency = requiredString('currency').toUpperCase();
    if (currency != 'XOF' && currency != 'XAF') {
      throw const FormatException('Devise de facture non prise en charge.');
    }

    final result = requiredString('result');
    if (result != 'CREATED' && result != 'EXISTING') {
      throw FormatException('Résultat de création inattendu : $result');
    }

    final alreadyExists = map['already_exists'];
    if (alreadyExists is! bool) {
      throw const FormatException('Indicateur already_exists invalide.');
    }

    return QrPaymentInvoiceModel(
      transactionId: requiredString('transaction_id'),
      escrowId: requiredString('escrow_id'),
      paymentToken: requiredString('payment_token'),
      merchantId: requiredString('merchant_id'),
      amount: amount,
      currency: currency,
      status: requiredString('status'),
      alreadyExists: alreadyExists,
    );
  }
}
