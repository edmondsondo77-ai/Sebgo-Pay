import '../entities/merchant_qr_identity.dart';
import '../repositories/customer_qr_payment_repository.dart';

class GetCustomerQrMerchantIdentity {
  final CustomerQrPaymentRepository repository;

  const GetCustomerQrMerchantIdentity(this.repository);

  Future<MerchantQrIdentity?> call(String merchantId) async {
    final normalizedMerchantId = merchantId.trim();

    if (!RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
      caseSensitive: false,
    ).hasMatch(normalizedMerchantId)) {
      throw ArgumentError('Identifiant marchand invalide.');
    }

    final identity =
        await repository.getMerchantQrIdentity(normalizedMerchantId);

    if (identity == null) return null;

    final businessName = identity.businessName.trim();
    final businessType = identity.businessType.trim();

    if (businessName.isEmpty || businessType.isEmpty) {
      return null;
    }

    return MerchantQrIdentity(
      merchantId: normalizedMerchantId,
      businessName: businessName,
      businessType: businessType,
    );
  }
}
