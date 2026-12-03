import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/domain/errors/phone_number_format_exception.dart';

void main() {
  group('PhoneNumberFormatException', () {
    test('conserve le message fourni', () {
      const exception = PhoneNumberFormatException(
        'Numéro de téléphone invalide',
      );

      expect(exception.message, 'Numéro de téléphone invalide');
    });

    test('retourne le message avec toString()', () {
      const exception = PhoneNumberFormatException(
        'Format de numéro incorrect',
      );

      expect(exception.toString(), 'Format de numéro incorrect');
    });

    test('peut être créée avec un message vide', () {
      const exception = PhoneNumberFormatException('');

      expect(exception.message, isEmpty);
      expect(exception.toString(), isEmpty);
    });
  });
}
