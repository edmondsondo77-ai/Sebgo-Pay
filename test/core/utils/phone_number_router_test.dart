import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/core/utils/phone_number_router.dart';

void main() {
  group('normalizeAndRoutePhoneNumber', () {
    group('Numéros locaux', () {
      test('formate correctement un numéro local burkinabé valide', () {
        final result = normalizeAndRoutePhoneNumber('70000000');

        expect(result.formattedPhone, '+22670000000');
        expect(result.countryName, 'Burkina Faso');
        expect(result.countryCode, '+226');
        expect(result.flagEmoji, '🇧🇫');
      });

      test('nettoie les espaces et le zéro initial pour le Burkina Faso', () {
        final result = normalizeAndRoutePhoneNumber(' 070 00 00 00 ');

        expect(result.formattedPhone, '+22670000000');
        expect(result.countryName, 'Burkina Faso');
      });

      test('utilise le pays par défaut fourni en paramètre', () {
        final result = normalizeAndRoutePhoneNumber(
          '241234567',
          defaultCountryCode: '+233',
        );

        expect(result.formattedPhone, '+233241234567');
        expect(result.countryName, 'Ghana');
        expect(result.countryCode, '+233');
        expect(result.flagEmoji, '🇬🇭');
      });
    });

    group('Routage international', () {
      test('identifie correctement un numéro ivoirien (+225)', () {
        final result = normalizeAndRoutePhoneNumber('+2250546155214');

        expect(result.formattedPhone, '+2250546155214');
        expect(result.countryName, "Côte d'Ivoire");
        expect(result.flagEmoji, '🇨🇮');
      });

      test('identifie correctement un numéro ghanéen (+233)', () {
        final result = normalizeAndRoutePhoneNumber('+233241234567');

        expect(result.formattedPhone, '+233241234567');
        expect(result.countryName, 'Ghana');
        expect(result.flagEmoji, '🇬🇭');
      });

      test('identifie correctement un numéro nigérian (+234)', () {
        final result = normalizeAndRoutePhoneNumber('+2348012345678');

        expect(result.formattedPhone, '+2348012345678');
        expect(result.countryName, 'Nigeria');
        expect(result.flagEmoji, '🇳🇬');
      });

      test('reconnaît le préfixe international 00', () {
        final result = normalizeAndRoutePhoneNumber('0022670000000');

        expect(result.formattedPhone, '+22670000000');
        expect(result.countryName, 'Burkina Faso');
      });

      test('reconnaît un indicatif international sans signe plus', () {
        final result = normalizeAndRoutePhoneNumber('22670000000');

        expect(result.formattedPhone, '+22670000000');
        expect(result.countryName, 'Burkina Faso');
      });
    });

    group('Validation des entrées', () {
      test('rejette un numéro trop court', () {
        expect(
          () => normalizeAndRoutePhoneNumber('5'),
          throwsA(isA<PhoneNumberFormatException>()),
        );
      });

      test('rejette une chaîne vide ou ne contenant que des espaces', () {
        expect(
          () => normalizeAndRoutePhoneNumber('   '),
          throwsA(isA<PhoneNumberFormatException>()),
        );
      });

      test('rejette les caractères non autorisés', () {
        expect(
          () => normalizeAndRoutePhoneNumber('70ABC000'),
          throwsA(isA<PhoneNumberFormatException>()),
        );
      });

      test('rejette un indicatif international non pris en charge', () {
        expect(
          () => normalizeAndRoutePhoneNumber('+999123456789'),
          throwsA(isA<PhoneNumberFormatException>()),
        );
      });

      test('rejette un numéro dépassant la limite E.164', () {
        expect(
          () => normalizeAndRoutePhoneNumber('+2341234567890123'),
          throwsA(isA<PhoneNumberFormatException>()),
        );
      });

      test('rejette un pays par défaut non pris en charge', () {
        expect(
          () => normalizeAndRoutePhoneNumber(
            '70000000',
            defaultCountryCode: '+999',
          ),
          throwsA(isA<PhoneNumberFormatException>()),
        );
      });
    });
  });
}
