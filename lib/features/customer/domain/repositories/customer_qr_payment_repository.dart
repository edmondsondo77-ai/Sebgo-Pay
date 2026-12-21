import '../entities/qr_payment_invoice.dart';
import '../entities/merchant_qr_identity.dart';

abstract interface class CustomerQrPaymentRepository {
  Future<QrPaymentInvoice> createInvoice({
    required String merchantId,
    required int amount,
    required String currency,
    required String requestId,
  });

  Future<MerchantQrIdentity?> getMerchantQrIdentity(String merchantId);
}
