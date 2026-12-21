import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/qr_payment_invoice_model.dart';

class CustomerQrPaymentRemoteDataSource {
  final SupabaseClient client;

  const CustomerQrPaymentRemoteDataSource(this.client);

  Future<QrPaymentInvoiceModel> createInvoice({
    required String merchantId,
    required int amount,
    required String currency,
    required String requestId,
  }) async {
    final response = await client.functions.invoke(
      'create-qr-payment',
      body: {
        'merchant_id': merchantId,
        'amount': amount,
        'currency': currency,
        'request_id': requestId,
      },
    );

    if (response.status < 200 || response.status >= 300) {
      throw Exception('La crÃ©ation de la facture QR a Ã©chouÃ©.');
    }

    final responseData = response.data;
    if (responseData is! Map) {
      throw const FormatException('RÃ©ponse serveur QR invalide.');
    }

    final invoice = responseData['invoice'];
    if (invoice is! Map) {
      throw const FormatException('Facture absente de la rÃ©ponse serveur.');
    }

    return QrPaymentInvoiceModel.fromMap(
      Map<String, dynamic>.from(invoice),
    );
  }

  Future<Map<String, dynamic>?> getMerchantQrIdentity(
    String merchantId,
  ) async {
    final response = await client.rpc(
      'get_public_merchant_qr_identity',
      params: {'p_merchant_id': merchantId},
    );

    if (response == null) return null;

    if (response is! List) {
      throw const FormatException(
        'Reponse invalide lors de la recherche du marchand.',
      );
    }

    if (response.isEmpty) return null;

    if (response.length != 1 || response.first is! Map) {
      throw const FormatException(
        'Reponse ambiguë lors de la recherche du marchand.',
      );
    }

    return Map<String, dynamic>.from(response.first as Map);
  }
}
