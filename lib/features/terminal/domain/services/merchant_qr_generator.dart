class MerchantQrGenerator {
  const MerchantQrGenerator();

  /// Genere le contenu du QR marchand SebGo Pay.
  ///
  /// Format : sebgo://merchant?merchant_id=<UUID>&version=1
  String generate(String merchantId) {
    final normalizedMerchantId = merchantId.trim();

    if (normalizedMerchantId.isEmpty) {
      throw StateError(
        'Identifiant marchand indisponible. Reconnectez-vous.',
      );
    }

    return Uri(
      scheme: 'sebgo',
      host: 'merchant',
      queryParameters: {
        'merchant_id': normalizedMerchantId,
        'version': '1',
      },
    ).toString();
  }
}
