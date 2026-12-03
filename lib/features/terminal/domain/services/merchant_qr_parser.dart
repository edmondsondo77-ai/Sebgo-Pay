import 'package:sebgo_pay/features/terminal/domain/entities/merchant_qr_data.dart';

/// Analyse et valide les QR codes marchands SebGo Pay.
///
/// Format attendu :
/// sebgo://merchant?merchant_id=<UUID>&version=1
class MerchantQrParser {
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  const MerchantQrParser();

  /// Retourne les données marchandes si le QR est valide.
  /// Retourne null si le contenu est invalide.
  MerchantQrData? parse(String? rawValue) {
    if (rawValue == null || rawValue.trim().isEmpty) {
      return null;
    }

    try {
      final uri = Uri.parse(rawValue.trim());

      if (uri.scheme != 'sebgo' || uri.host != 'merchant') {
        return null;
      }

      final merchantId = uri.queryParameters['merchant_id'];
      final version = uri.queryParameters['version'];

      if (merchantId == null ||
          merchantId.isEmpty ||
          version != '1' ||
          !_uuidRegex.hasMatch(merchantId)) {
        return null;
      }

      return MerchantQrData(
        merchantId: merchantId,
        version: 1,
      );
    } on FormatException {
      return null;
    }
  }
}
