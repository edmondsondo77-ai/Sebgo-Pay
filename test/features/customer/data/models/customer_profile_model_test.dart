import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/customer/data/models/customer_profile_model.dart';

void main() {
  group('CustomerProfileModel', () {
    test('convertit correctement les données avec fromMap', () {
      final model = CustomerProfileModel.fromMap({
        'full_name': 'Edmond Sondo',
        'country_code': 'BF',
        'currency': 'XOF',
      });

      expect(model.fullName, 'Edmond Sondo');
      expect(model.countryCode, 'BF');
      expect(model.currency, 'XOF');
    });

    test('supprime les espaces inutiles des champs', () {
      final model = CustomerProfileModel.fromMap({
        'full_name': '  Edmond Sondo  ',
        'country_code': ' BF ',
        'currency': ' XOF ',
      });

      expect(model.fullName, 'Edmond Sondo');
      expect(model.countryCode, 'BF');
      expect(model.currency, 'XOF');
    });

    test('rejette un nom absent', () {
      expect(
        () => CustomerProfileModel.fromMap({
          'country_code': 'BF',
          'currency': 'XOF',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejette un code pays absent', () {
      expect(
        () => CustomerProfileModel.fromMap({
          'full_name': 'Edmond Sondo',
          'currency': 'XOF',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejette une devise absente', () {
      expect(
        () => CustomerProfileModel.fromMap({
          'full_name': 'Edmond Sondo',
          'country_code': 'BF',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejette les champs vides ou composés uniquement d’espaces', () {
      expect(
        () => CustomerProfileModel.fromMap({
          'full_name': '   ',
          'country_code': 'BF',
          'currency': 'XOF',
        }),
        throwsA(isA<FormatException>()),
      );

      expect(
        () => CustomerProfileModel.fromMap({
          'full_name': 'Edmond Sondo',
          'country_code': '',
          'currency': 'XOF',
        }),
        throwsA(isA<FormatException>()),
      );

      expect(
        () => CustomerProfileModel.fromMap({
          'full_name': 'Edmond Sondo',
          'country_code': 'BF',
          'currency': '   ',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejette une valeur de type incorrect', () {
      expect(
        () => CustomerProfileModel.fromMap({
          'full_name': 123,
          'country_code': 'BF',
          'currency': 'XOF',
        }),
        throwsA(isA<FormatException>()),
      );
    });
    test('convertit correctement le modèle avec toMap', () {
      const model = CustomerProfileModel(
        fullName: 'Edmond Sondo',
        countryCode: 'BF',
        currency: 'XOF',
      );

      expect(
        model.toMap(),
        {
          'full_name': 'Edmond Sondo',
          'country_code': 'BF',
          'currency': 'XOF',
        },
      );
    });
  });
}
