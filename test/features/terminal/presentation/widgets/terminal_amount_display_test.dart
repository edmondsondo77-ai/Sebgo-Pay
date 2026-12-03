import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/terminal/presentation/widgets/terminal_amount_display.dart';

void main() {
  Widget createTestWidget({
    String amount = '0',
    String currency = 'XOF',
    bool isDark = false,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: TerminalAmountDisplay(
          amount: amount,
          currency: currency,
          isDark: isDark,
        ),
      ),
    );
  }

  group('TerminalAmountDisplay', () {
    testWidgets('affiche le montant et la devise', (tester) async {
      await tester.pumpWidget(
        createTestWidget(amount: '1500', currency: 'XOF'),
      );

      expect(find.text('MONTANT DE LA TRANSACTION'), findsOneWidget);
      expect(find.text('1 500'), findsOneWidget);
      expect(find.text('XOF'), findsOneWidget);
    });

    testWidgets('formate les montants avec plusieurs milliers', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(amount: '1234567'),
      );

      expect(find.text('1 234 567'), findsOneWidget);
    });

    testWidgets('affiche zero lorsque le montant est vide ou nul', (
      tester,
    ) async {
      await tester.pumpWidget(createTestWidget(amount: ''));

      expect(find.text('0'), findsOneWidget);

      await tester.pumpWidget(createTestWidget(amount: '0'));

      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('affiche une devise differente', (tester) async {
      await tester.pumpWidget(
        createTestWidget(amount: '2500', currency: 'EUR'),
      );

      expect(find.text('2 500'), findsOneWidget);
      expect(find.text('EUR'), findsOneWidget);
    });

    testWidgets('adapte un montant tres long sans debordement', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          amount: '123456789012345678901234567890',
        ),
      );

      expect(
        find.text('123 456 789 012 345 678 901 234 567 890'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('prend en charge le theme sombre', (tester) async {
      await tester.pumpWidget(
        createTestWidget(amount: '1000', isDark: true),
      );

      expect(find.text('1 000'), findsOneWidget);
      expect(find.text('XOF'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
