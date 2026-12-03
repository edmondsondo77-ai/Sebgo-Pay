import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:sebgo_pay/features/terminal/data/services/share_plus_invoice_sharer.dart';
import 'package:sebgo_pay/features/terminal/domain/services/invoice_sharer.dart';

class FakeSharePlatform extends SharePlatform {
  ShareResult result = const ShareResult(
    'shared',
    ShareResultStatus.success,
  );

  String? receivedText;
  String? receivedSubject;

  @override
  Future<ShareResult> share(
    String text, {
    String? subject,
    Rect? sharePositionOrigin,
  }) async {
    receivedText = text;
    receivedSubject = subject;
    return result;
  }
}

void main() {
  late SharePlatform originalPlatform;
  late FakeSharePlatform fakePlatform;
  late SharePlusInvoiceSharer sharer;

  setUp(() {
    originalPlatform = SharePlatform.instance;
    fakePlatform = FakeSharePlatform();
    SharePlatform.instance = fakePlatform;
    sharer = const SharePlusInvoiceSharer();
  });

  tearDown(() {
    SharePlatform.instance = originalPlatform;
  });

  group('SharePlusInvoiceSharer', () {
    test('transmet le message et le sujet et retourne shared', () async {
      const message = 'Facture SebGo Pay : 15 000 XOF';
      const subject = 'Facture de paiement';

      final result = await sharer.share(
        message: message,
        subject: subject,
      );

      expect(fakePlatform.receivedText, message);
      expect(fakePlatform.receivedSubject, subject);
      expect(result, InvoiceShareResult.shared);
    });

    test('retourne dismissed lorsque le partage est annulé', () async {
      fakePlatform.result = const ShareResult(
        '',
        ShareResultStatus.dismissed,
      );

      final result = await sharer.share(
        message: 'Facture SebGo Pay',
        subject: 'Facture',
      );

      expect(result, InvoiceShareResult.dismissed);
    });

    test('retourne dismissed lorsque le résultat est unavailable', () async {
      fakePlatform.result = ShareResult.unavailable;

      final result = await sharer.share(
        message: 'Facture SebGo Pay',
        subject: 'Facture',
      );

      expect(result, InvoiceShareResult.dismissed);
    });
  });
}
