import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/terminal/presentation/widgets/terminal_action_button.dart';

void main() {
  Widget createTestWidget({
    String label = 'Scanner',
    IconData icon = Icons.qr_code_scanner,
    bool isPrimary = false,
    bool isDark = false,
    VoidCallback? onPressed,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 220,
            child: TerminalActionButton(
              label: label,
              icon: icon,
              isPrimary: isPrimary,
              isDark: isDark,
              onPressed: onPressed,
            ),
          ),
        ),
      ),
    );
  }

  group('TerminalActionButton', () {
    testWidgets('affiche le libelle et l icone', (tester) async {
      await tester.pumpWidget(createTestWidget());

      expect(find.text('Scanner'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
    });

    testWidgets('declenche le callback du bouton secondaire', (
      tester,
    ) async {
      var callCount = 0;

      await tester.pumpWidget(
        createTestWidget(
          onPressed: () => callCount++,
        ),
      );

      await tester.tap(find.text('Scanner'));
      await tester.pump();

      expect(callCount, 1);
    });

    testWidgets('affiche un bouton principal', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          label: 'Mon QR',
          icon: Icons.qr_code,
          isPrimary: true,
          onPressed: () {},
        ),
      );

      expect(find.text('Mon QR'), findsOneWidget);
      expect(find.byType(ElevatedButton), findsOneWidget);
    });

    testWidgets('declenche le callback du bouton principal', (
      tester,
    ) async {
      var callCount = 0;

      await tester.pumpWidget(
        createTestWidget(
          label: 'Mon QR',
          isPrimary: true,
          onPressed: () => callCount++,
        ),
      );

      await tester.tap(find.text('Mon QR'));
      await tester.pump();

      expect(callCount, 1);
    });

    testWidgets('desactive le bouton lorsque le callback est nul', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(onPressed: null),
      );

      final button = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );

      expect(button.onPressed, isNull);
    });

    testWidgets('prend en charge le theme sombre', (tester) async {
      await tester.pumpWidget(
        createTestWidget(isDark: true),
      );

      expect(find.text('Scanner'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('gere un libelle long sans erreur', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          label: "Envoyer de l'argent vers un autre compte",
        ),
      );

      expect(
        find.text("Envoyer de l'argent vers un autre compte"),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
