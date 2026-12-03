import 'package:share_plus/share_plus.dart';

import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';

class SharePlusInvoiceSharer implements InvoiceSharer {
  const SharePlusInvoiceSharer();

  @override
  Future<InvoiceShareResult> share({
    required String message,
    required String subject,
  }) async {
    final result = await Share.share(
      message,
      subject: subject,
    );

    return result.status == ShareResultStatus.success
        ? InvoiceShareResult.shared
        : InvoiceShareResult.dismissed;
  }
}
