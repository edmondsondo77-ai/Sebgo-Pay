import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/core/constants/supported_countries.dart';

void main() {
  group('supportedCountriesForAuth', () {
    test('contient les 15 pays actuellement proposés', () {
      expect(supportedCountriesForAuth, hasLength(15));
    });

    test('conserve le Burkina Faso comme pays par défaut', () {
      final burkina = supportedCountriesForAuth['BF']!;

      expect(burkina['name'], 'Burkina Faso');
      expect(burkina['dial'], '+226');
      expect(burkina['flag'], '🇧🇫');
      expect(burkina['currency'], 'XOF');
      expect(burkina['minLength'], 8);
      expect(burkina['maxLength'], 8);
    });

    test('conserve les indicatifs et devises des pays principaux', () {
      expect(supportedCountriesForAuth['CI']!['dial'], '+225');
      expect(supportedCountriesForAuth['SN']!['dial'], '+221');
      expect(supportedCountriesForAuth['ML']!['dial'], '+223');
      expect(supportedCountriesForAuth['GH']!['currency'], 'GHS');
      expect(supportedCountriesForAuth['NG']!['currency'], 'NGN');
    });

    test('chaque pays possède des données cohérentes', () {
      for (final entry in supportedCountriesForAuth.entries) {
        final country = entry.value;

        expect(entry.key, hasLength(2));
        expect(country['name'], isA<String>());
        expect(country['dial'], startsWith('+'));
        expect(country['flag'], isA<String>());
        expect(country['currency'], isA<String>());

        final minLength = country['minLength'] as int;
        final maxLength = country['maxLength'] as int;

        expect(minLength, greaterThan(0));
        expect(maxLength, greaterThanOrEqualTo(minLength));
      }
    });

    test('ne contient pas les anciens drapeaux mal encodés', () {
      for (final country in supportedCountriesForAuth.values) {
        expect(country['flag'], isNot(contains('ðŸ')));
      }
    });

    test('ne modifie pas la sélection des pays des écrans', () {
      expect(supportedCountriesForAuth.containsKey('BF'), isTrue);
      expect(supportedCountriesForAuth.containsKey('CV'), isTrue);
      expect(supportedCountriesForAuth.containsKey('MR'), isFalse);
    });
  });
}
