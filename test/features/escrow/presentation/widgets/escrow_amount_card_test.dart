import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/escrow/presentation/widgets/escrow_amount_card.dart';

void main() {
  testWidgets('affiche le montant et la devise', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EscrowAmountCard(
            amount: 12500,
            currency: 'XOF',
          ),
        ),
      ),
    );

    expect(find.text('Montant réclamé par le vendeur'), findsOneWidget);
    expect(find.text('12500'), findsOneWidget);
    expect(find.text('XOF'), findsOneWidget);
  });

  testWidgets('affiche le libellé personnalisé', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EscrowAmountCard(
            amount: 5000,
            currency: 'XOF',
            label: 'Total à régler',
          ),
        ),
      ),
    );

    expect(find.text('Total à régler'), findsOneWidget);
  });
}
