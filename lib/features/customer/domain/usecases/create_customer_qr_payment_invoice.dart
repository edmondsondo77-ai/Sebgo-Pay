import '../entities/qr_payment_invoice.dart';
import '../repositories/customer_qr_payment_repository.dart';

class CreateCustomerQrPaymentInvoice {
  final CustomerQrPaymentRepository repository;

  const CreateCustomerQrPaymentInvoice(this.repository);

  Future<QrPaymentInvoice> call({
    required String merchantId,
    required int amount,
    required String currency,
    required String requestId,
  }) {
    final normalizedMerchantId = merchantId.trim();
    final normalizedRequestId = requestId.trim();
    final normalizedCurrency = currency.trim().toUpperCase();

    if (normalizedMerchantId.isEmpty ||
        normalizedRequestId.isEmpty ||
        amount <= 0 ||
        !RegExp(r'^[0-9a-f-]{36}$', caseSensitive: false)
            .hasMatch(normalizedMerchantId) ||
        !RegExp(r'^[0-9a-f-]{36}$', caseSensitive: false)
            .hasMatch(normalizedRequestId) ||
        !{'XOF', 'XAF'}.contains(normalizedCurrency)) {
      throw ArgumentError('Paramètres de paiement QR invalides.');
    }

    return repository.createInvoice(
      merchantId: normalizedMerchantId,
      amount: amount,
      currency: normalizedCurrency,
      requestId: normalizedRequestId,
    );
  }
}
