import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:sebgo_pay/features/terminal/presentation/widgets/merchant_qr_dialog.dart';

Future<void> openMerchantQrDialog(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (_) => const MerchantQrDialog(
                    data: 'sebgo://merchant?merchant_id=test&version=1',
                  ),
                );
              },
              child: const Text('Ouvrir le QR'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('Ouvrir le QR'));
  await tester.pumpAndSettle();
}

void main() {
  group('MerchantQrDialog', () {
    testWidgets(
      'affiche le QR marchand et ses informations',
      (tester) async {
        await openMerchantQrDialog(tester);

        expect(find.text('Mon QR marchand'), findsOneWidget);
        expect(find.textContaining('Présentez ce QR code'), findsOneWidget);
        expect(
          find.text('Paiement de proximité SebGo Pay'),
          findsOneWidget,
        );
        expect(find.byType(QrImageView), findsOneWidget);
        expect(find.text('Fermer'), findsOneWidget);
      },
    );

    testWidgets(
      'ferme le dialogue lorsque le bouton Fermer est utilisé',
      (tester) async {
        await openMerchantQrDialog(tester);

        expect(find.text('Mon QR marchand'), findsOneWidget);

        await tester.tap(find.text('Fermer'));
        await tester.pumpAndSettle();

        expect(find.text('Mon QR marchand'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
