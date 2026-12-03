import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/presentation/widgets/phone_input.dart';

void main() {
  late TextEditingController controller;
  late int countryTapCount;
  late String changedValue;

  Future<void> pumpPhoneInput(
    WidgetTester tester, {
    int maxLength = 8,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PhoneInput(
              controller: controller,
              countryFlag: '🇧🇫',
              dialCode: '+226',
              maxLength: maxLength,
              onCountryTap: () => countryTapCount++,
              onChanged: (value) => changedValue = value,
            ),
          ),
        ),
      ),
    );
  }

  setUp(() {
    controller = TextEditingController();
    countryTapCount = 0;
    changedValue = '';
  });

  tearDown(() {
    controller.dispose();
  });

  group('PhoneInput', () {
    testWidgets('affiche le drapeau, l indicatif et le champ téléphone',
        (tester) async {
      await pumpPhoneInput(tester);

      expect(find.text('🇧🇫'), findsOneWidget);
      expect(find.text('+226'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Numéro de téléphone'), findsOneWidget);
    });

    testWidgets('ouvre le sélecteur lorsque le pays est touché',
        (tester) async {
      await pumpPhoneInput(tester);

      await tester.tap(find.text('+226'));
      await tester.pump();

      expect(countryTapCount, 1);
    });

    testWidgets('utilise le clavier téléphonique', (tester) async {
      await pumpPhoneInput(tester);

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(textField.keyboardType, TextInputType.phone);
    });

    testWidgets('limite la longueur du numéro selon le pays', (tester) async {
      await pumpPhoneInput(tester, maxLength: 10);

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(textField.maxLength, 10);
    });

    testWidgets('filtre les caractères non numériques et notifie le parent',
        (tester) async {
      await pumpPhoneInput(tester);

      await tester.enterText(find.byType(TextField), '70ab12cd');
      await tester.pump();

      expect(controller.text, '7012');
      expect(changedValue, '7012');
    });
    testWidgets('utilise l’action clavier done', (tester) async {
      await pumpPhoneInput(tester);

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(textField.textInputAction, TextInputAction.done);
    });

    testWidgets('active l’autoremplissage du téléphone', (tester) async {
      await pumpPhoneInput(tester);

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(
        textField.autofillHints,
        const [AutofillHints.telephoneNumber],
      );
    });

    testWidgets('masque le compteur de caractères', (tester) async {
      await pumpPhoneInput(tester);

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(textField.decoration!.counterText, '');
    });
  });
}
