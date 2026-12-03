/// Données extraites d'un QR code marchand SebGo Pay valide.
class MerchantQrData {
  const MerchantQrData({
    required this.merchantId,
    required this.version,
  });

  final String merchantId;
  final int version;
}
