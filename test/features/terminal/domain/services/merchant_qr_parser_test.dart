import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/domain/services/merchant_qr_parser.dart';

void main() {
  const parser = MerchantQrParser();
  const merchantId = '123e4567-e89b-42d3-a456-426614174000';

  group('MerchantQrParser', () {
    test('accepte un QR marchand valide', () {
      final result = parser.parse(
        'sebgo://merchant?merchant_id=$merchantId&version=1',
      );

      expect(result, isNotNull);
      expect(result!.merchantId, merchantId);
      expect(result.version, 1);
    });

    test('accepte un UUID en majuscules', () {
      final result = parser.parse(
        'sebgo://merchant?merchant_id=${merchantId.toUpperCase()}&version=1',
      );

      expect(result, isNotNull);
      expect(result!.merchantId, merchantId.toUpperCase());
    });

    test('rejette une valeur nulle', () {
      expect(parser.parse(null), isNull);
    });

    test('rejette une chaîne vide', () {
      expect(parser.parse(''), isNull);
    });

    test('rejette une chaîne contenant uniquement des espaces', () {
      expect(parser.parse('   '), isNull);
    });

    test('rejette une URL avec un mauvais protocole', () {
      expect(
        parser.parse(
          'https://merchant?merchant_id=$merchantId&version=1',
        ),
        isNull,
      );
    });

    test('rejette un QR destiné à un autre type de compte', () {
      expect(
        parser.parse(
          'sebgo://customer?merchant_id=$merchantId&version=1',
        ),
        isNull,
      );
    });

    test('rejette un identifiant marchand absent', () {
      expect(
        parser.parse('sebgo://merchant?version=1'),
        isNull,
      );
    });

    test('rejette une version non prise en charge', () {
      expect(
        parser.parse(
          'sebgo://merchant?merchant_id=$merchantId&version=2',
        ),
        isNull,
      );
    });

    test('rejette un identifiant qui ne respecte pas le format UUID', () {
      expect(
        parser.parse(
          'sebgo://merchant?merchant_id=identifiant-invalide&version=1',
        ),
        isNull,
      );
    });

    test('rejette un UUID avec une mauvaise variante', () {
      expect(
        parser.parse(
          'sebgo://merchant?merchant_id=123e4567-e89b-42d3-7456-426614174000&version=1',
        ),
        isNull,
      );
    });
    test('rejette une URI avec une adresse IPv6 mal formée', () {
      expect(
        parser.parse('sebgo://[invalid'),
        isNull,
      );
    });
  });
}
