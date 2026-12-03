import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/features/terminal/presentation/controllers/terminal_amount_input.dart';

void main() {
  group('TerminalAmountInput', () {
    late TerminalAmountInput input;

    setUp(() {
      input = TerminalAmountInput();
    });

    test('commence avec le montant à zéro', () {
      expect(input.value, '0');
    });

    test('ajoute les chiffres saisis', () {
      input.handleKey('1');
      input.handleKey('2');
      input.handleKey('5');
      expect(input.value, '125');
    });

    test('remplace le zéro initial', () {
      input.handleKey('7');
      expect(input.value, '7');
    });

    test('C réinitialise le montant', () {
      input.handleKey('1');
      input.handleKey('2');
      input.handleKey('C');
      expect(input.value, '0');
    });

    test('X supprime le dernier chiffre', () {
      input.handleKey('1');
      input.handleKey('2');
      input.handleKey('3');
      input.handleKey('X');
      expect(input.value, '12');
    });

    test('X sur le dernier chiffre rétablit zéro', () {
      input.handleKey('5');
      input.handleKey('X');
      expect(input.value, '0');
    });

    test('limite la saisie à neuf chiffres', () {
      for (final digit in '1234567890'.split('')) {
        input.handleKey(digit);
      }
      expect(input.value, '123456789');
    });

    test('ignore les caractères inconnus', () {
      input.handleKey('1');
      input.handleKey('A');
      input.handleKey('-');
      input.handleKey('12');
      expect(input.value, '1');
    });
  });
}
