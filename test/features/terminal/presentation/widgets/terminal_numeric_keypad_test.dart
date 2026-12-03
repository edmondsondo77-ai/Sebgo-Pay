import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/terminal/presentation/widgets/terminal_numeric_keypad.dart';

void main() {
  Widget createTestWidget({
    bool isDark = false,
    bool isLoading = false,
    ValueChanged<String>? onPressKey,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: TerminalNumericKeypad(
          isDark: isDark,
          isLoading: isLoading,
          onPressKey: onPressKey ?? (_) {},
        ),
      ),
    );
  }

  group('TerminalNumericKeypad', () {
    testWidgets('affiche les dix chiffres', (tester) async {
      await tester.pumpWidget(createTestWidget());

      for (var digit = 0; digit <= 9; digit++) {
        expect(find.text('$digit'), findsOneWidget);
      }
    });

    testWidgets('transmet le chiffre selectionne', (tester) async {
      String? pressedKey;

      await tester.pumpWidget(
        createTestWidget(
          onPressKey: (value) => pressedKey = value,
        ),
      );

      await tester.tap(find.text('5'));
      await tester.pump();

      expect(pressedKey, '5');
    });

    testWidgets('transmet correctement la touche zero', (tester) async {
      String? pressedKey;

      await tester.pumpWidget(
        createTestWidget(
          onPressKey: (value) => pressedKey = value,
        ),
      );

      await tester.tap(find.text('0'));
      await tester.pump();

      expect(pressedKey, '0');
    });

    testWidgets('transmet la commande C pour effacer', (tester) async {
      String? pressedKey;

      await tester.pumpWidget(
        createTestWidget(
          onPressKey: (value) => pressedKey = value,
        ),
      );

      await tester.tap(find.text('C'));
      await tester.pump();

      expect(pressedKey, 'C');
    });

    testWidgets('transmet la commande X pour supprimer un chiffre', (
      tester,
    ) async {
      String? pressedKey;

      await tester.pumpWidget(
        createTestWidget(
          onPressKey: (value) => pressedKey = value,
        ),
      );

      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();

      expect(pressedKey, 'X');
    });

    testWidgets('desactive les touches pendant le chargement', (
      tester,
    ) async {
      String? pressedKey;

      await tester.pumpWidget(
        createTestWidget(
          isLoading: true,
          onPressKey: (value) => pressedKey = value,
        ),
      );

      await tester.tap(find.text('1'));
      await tester.tap(find.text('C'));
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      await tester.pump();

      expect(pressedKey, isNull);
    });

    testWidgets('fonctionne avec le theme sombre', (tester) async {
      await tester.pumpWidget(
        createTestWidget(isDark: true),
      );

      expect(find.text('0'), findsOneWidget);
      expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
