import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/escrow/presentation/widgets/buyer_phone_field.dart';

void main() {
  testWidgets('affiche le libellé et le texte indicatif par défaut',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuyerPhoneField(controller: controller),
        ),
      ),
    );

    expect(find.text('Numéro de téléphone (payeur)'), findsOneWidget);
    expect(find.text('Ex. : +226 70 00 00 00'), findsOneWidget);
  });

  testWidgets('affiche les libellés personnalisés', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuyerPhoneField(
            controller: controller,
            label: 'Téléphone client',
            hintText: 'Saisir le numéro',
          ),
        ),
      ),
    );

    expect(find.text('Téléphone client'), findsOneWidget);
    expect(find.text('Saisir le numéro'), findsOneWidget);
  });

  testWidgets('transmet la saisie au contrôleur fourni', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuyerPhoneField(controller: controller),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '+22670000000');

    expect(controller.text, '+22670000000');
  });

  testWidgets('utilise le clavier téléphonique', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuyerPhoneField(controller: controller),
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));

    expect(field.keyboardType, TextInputType.phone);
  });

  testWidgets('désactive la saisie lorsque enabled est false', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuyerPhoneField(
            controller: controller,
            enabled: false,
          ),
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));

    expect(field.enabled, isFalse);
  });
}
