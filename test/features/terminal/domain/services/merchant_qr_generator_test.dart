import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/domain/services/merchant_qr_generator.dart';

void main() {
  group('MerchantQrGenerator', () {
    const generator = MerchantQrGenerator();
    const merchantId = 'f333cc92-63cd-458b-9a3d-fe9875d72108';

    test('genere le format QR marchand attendu', () {
      final result = generator.generate(merchantId);

      expect(
        result,
        'sebgo://merchant?merchant_id=$merchantId&version=1',
      );
    });

    test('supprime les espaces autour de l identifiant', () {
      final result = generator.generate('  $merchantId  ');

      expect(
        result,
        'sebgo://merchant?merchant_id=$merchantId&version=1',
      );
    });

    test('refuse un identifiant marchand vide', () {
      expect(
        () => generator.generate('   '),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Identifiant marchand indisponible. Reconnectez-vous.',
          ),
        ),
      );
    });
  });
}
