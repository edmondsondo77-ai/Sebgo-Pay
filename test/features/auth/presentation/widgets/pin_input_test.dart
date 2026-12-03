import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/presentation/widgets/pin_input.dart';

void main() {
  late TextEditingController controller;

  Future<void> pumpPinInput(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PinInput(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'PIN',
            ),
          ),
        ),
      ),
    );
  }

  setUp(() {
    controller = TextEditingController();
  });

  tearDown(() {
    controller.dispose();
  });

  group('PinInput', () {
    testWidgets('affiche le champ de saisie PIN', (tester) async {
      await pumpPinInput(tester);

      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('PIN'), findsOneWidget);
    });

    testWidgets('masque les caractères saisis', (tester) async {
      await pumpPinInput(tester);

      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();

      final field = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(field.obscureText, isTrue);
      expect(controller.text, '1234');
    });

    testWidgets('utilise le clavier numérique', (tester) async {
      await pumpPinInput(tester);

      final field = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(field.keyboardType, TextInputType.number);
      expect(field.textInputAction, TextInputAction.done);
    });

    testWidgets('limite la saisie à quatre chiffres', (tester) async {
      await pumpPinInput(tester);

      final field = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(field.maxLength, 4);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();

      expect(controller.text, '1234');
    });

    testWidgets('filtre les caractères non numériques', (tester) async {
      await pumpPinInput(tester);

      await tester.enterText(find.byType(TextField), '12ab34');
      await tester.pump();

      expect(controller.text, '1234');
    });
    testWidgets('conserve la décoration personnalisée', (tester) async {
      await pumpPinInput(tester);

      final field = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(field.decoration!.labelText, 'PIN');
      expect(field.decoration!.counterText, '');
    });

    testWidgets('affiche l’indication de quatre points', (tester) async {
      await pumpPinInput(tester);

      final field = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(field.decoration!.hintText, '....');
    });

    testWidgets('permet d’effacer le PIN', (tester) async {
      await pumpPinInput(tester);

      await tester.enterText(find.byType(TextField), '1234');
      await tester.enterText(find.byType(TextField), '');

      expect(controller.text, isEmpty);
    });
  });
}
