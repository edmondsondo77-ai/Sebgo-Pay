import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/auth/presentation/widgets/otp_input.dart';

void main() {
  late TextEditingController controller;

  setUp(() {
    controller = TextEditingController();
  });

  tearDown(() {
    controller.dispose();
  });

  Widget buildTestWidget() {
    return MaterialApp(
      home: Scaffold(
        body: OtpInput(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Code OTP',
          ),
        ),
      ),
    );
  }

  group('OtpInput', () {
    testWidgets('centre le texte du code OTP', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(textField.textAlign, TextAlign.center);
    });

    testWidgets('conserve la décoration et masque le compteur', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(textField.decoration!.labelText, 'Code OTP');
      expect(textField.decoration!.counterText, '');
      expect(textField.decoration!.hintText, '......');
    });
    testWidgets('affiche le champ OTP et son indicateur', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.byType(OtpInput), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('......'), findsOneWidget);
      expect(find.text('Code OTP'), findsOneWidget);
    });

    testWidgets('utilise le clavier numérique et l’action done',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(textField.keyboardType, TextInputType.number);
      expect(textField.textInputAction, TextInputAction.done);
    });

    testWidgets('active l’autoremplissage du code OTP', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(
        textField.autofillHints,
        const [AutofillHints.oneTimeCode],
      );
    });

    testWidgets('refuse les caractères non numériques', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.enterText(find.byType(TextField), '12a34b');

      expect(controller.text, '1234');
    });

    testWidgets('limite la saisie à six chiffres', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final textField = tester.widget<TextField>(
        find.byType(TextField),
      );

      expect(textField.maxLength, 6);

      await tester.enterText(find.byType(TextField), '12345678');

      expect(controller.text, '123456');
    });
    testWidgets('accepte exactement six chiffres', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.enterText(find.byType(TextField), '123456');

      expect(controller.text, '123456');
    });

    testWidgets('permet d’effacer le code OTP', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.enterText(find.byType(TextField), '123456');
      await tester.enterText(find.byType(TextField), '');

      expect(controller.text, isEmpty);
    });

    testWidgets('affiche un code déjà présent dans le contrôleur',
        (tester) async {
      controller.text = '654321';

      await tester.pumpWidget(buildTestWidget());

      expect(find.text('654321'), findsOneWidget);
      expect(controller.text, '654321');
    });
  });
}
