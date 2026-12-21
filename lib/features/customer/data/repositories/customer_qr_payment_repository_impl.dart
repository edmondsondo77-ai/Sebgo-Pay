import '../../domain/entities/qr_payment_invoice.dart';
import '../../domain/entities/merchant_qr_identity.dart';
import '../../domain/repositories/customer_qr_payment_repository.dart';
import '../datasources/customer_qr_payment_remote_datasource.dart';

class CustomerQrPaymentRepositoryImpl implements CustomerQrPaymentRepository {
  final CustomerQrPaymentRemoteDataSource dataSource;

  const CustomerQrPaymentRepositoryImpl(this.dataSource);

  @override
  Future<QrPaymentInvoice> createInvoice({
    required String merchantId,
    required int amount,
    required String currency,
    required String requestId,
  }) {
    return dataSource.createInvoice(
      merchantId: merchantId,
      amount: amount,
      currency: currency,
      requestId: requestId,
    );
  }

  @override
  Future<MerchantQrIdentity?> getMerchantQrIdentity(String merchantId) async {
    final row = await dataSource.getMerchantQrIdentity(merchantId);

    if (row == null) return null;

    final businessName = row['business_name'];
    final businessType = row['business_type'];

    if (businessName is! String || businessType is! String) {
      throw const FormatException('Identite commerciale invalide.');
    }

    return MerchantQrIdentity(
      merchantId: merchantId,
      businessName: businessName,
      businessType: businessType,
    );
  }
}
