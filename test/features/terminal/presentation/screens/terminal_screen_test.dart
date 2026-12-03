import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sebgo_pay/features/terminal/presentation/screens/terminal_screen.dart';

void main() {
  Widget createTestWidget({
    String amount = '0',
    String currency = 'XOF',
    bool isDark = false,
    bool isLoading = false,
    ValueChanged<String>? onPressKey,
    VoidCallback? onScanQr,
    VoidCallback? onShowMyQr,
    VoidCallback? onShareInvoice,
    VoidCallback? onSendMoneyP2P,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: TabTerminalWidget(
          amount: amount,
          currency: currency,
          isDark: isDark,
          isLoading: isLoading,
          onPressKey: onPressKey ?? (_) {},
          onScanQr: onScanQr ?? () {},
          onShowMyQr: onShowMyQr ?? () {},
          onShareInvoice: onShareInvoice ?? () {},
          onSendMoneyP2P: onSendMoneyP2P ?? () {},
        ),
      ),
    );
  }

  group('TabTerminalWidget', () {
    group('Affichage et formatage', () {
      testWidgets(
        'affiche le montant initial et la devise',
        (tester) async {
          await tester.pumpWidget(
            createTestWidget(
              amount: '1500',
              currency: 'XOF',
            ),
          );

          expect(find.text('MONTANT DE LA TRANSACTION'), findsOneWidget);
          expect(find.text('1 500'), findsOneWidget);
          expect(find.text('XOF'), findsOneWidget);
        },
      );

      testWidgets(
        'formate correctement les montants avec séparateurs de milliers',
        (tester) async {
          await tester.pumpWidget(
            createTestWidget(amount: '1234567'),
          );

          expect(find.text('1 234 567'), findsOneWidget);
        },
      );

      testWidgets(
        'affiche zéro lorsque le montant est nul',
        (tester) async {
          await tester.pumpWidget(
            createTestWidget(amount: '0'),
          );

          expect(find.text('0'), findsAtLeastNWidgets(1));
        },
      );

      testWidgets(
        'adapte un montant très long sans provoquer de débordement',
        (tester) async {
          await tester.pumpWidget(
            createTestWidget(amount: '123456789012345678901234567890'),
          );

          expect(
            find.text('123 456 789 012 345 678 901 234 567 890'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    });

    group('Pavé numérique', () {
      testWidgets(
        'transmet le chiffre sélectionné au callback du clavier',
        (tester) async {
          String? pressedKey;

          await tester.pumpWidget(
            createTestWidget(
              onPressKey: (value) => pressedKey = value,
            ),
          );

          await tester.tap(find.text('1'));
          await tester.pump();

          expect(pressedKey, '1');
        },
      );

      testWidgets(
        'transmet la commande C pour effacer le montant',
        (tester) async {
          String? pressedKey;

          await tester.pumpWidget(
            createTestWidget(
              amount: '1500',
              onPressKey: (value) => pressedKey = value,
            ),
          );

          await tester.tap(find.text('C'));
          await tester.pump();

          expect(pressedKey, 'C');
        },
      );

      testWidgets(
        'transmet la commande X pour supprimer le dernier chiffre',
        (tester) async {
          String? pressedKey;

          await tester.pumpWidget(
            createTestWidget(
              amount: '1500',
              onPressKey: (value) => pressedKey = value,
            ),
          );

          await tester.tap(find.byIcon(Icons.backspace_outlined));
          await tester.pump();

          expect(pressedKey, 'X');
        },
      );

      testWidgets(
        'transmet correctement la touche zéro',
        (tester) async {
          String? pressedKey;

          await tester.pumpWidget(
            createTestWidget(
              amount: '1500',
              onPressKey: (value) => pressedKey = value,
            ),
          );

          await tester.tap(find.text('0'));
          await tester.pump();

          expect(pressedKey, '0');
        },
      );

      testWidgets(
        'transmet correctement la touche neuf',
        (tester) async {
          String? pressedKey;

          await tester.pumpWidget(
            createTestWidget(
              onPressKey: (value) => pressedKey = value,
            ),
          );

          await tester.tap(find.text('9'));
          await tester.pump();

          expect(pressedKey, '9');
        },
      );

      testWidgets(
        'désactive les touches numériques pendant le chargement',
        (tester) async {
          String? pressedKey;

          await tester.pumpWidget(
            createTestWidget(
              amount: '1500',
              isLoading: true,
              onPressKey: (value) => pressedKey = value,
            ),
          );

          await tester.tap(find.text('1'));
          await tester.pump();

          expect(pressedKey, isNull);
          expect(
            find.byWidgetPredicate(
              (widget) => widget is LinearProgressIndicator,
            ),
            findsOneWidget,
          );
        },
      );
    });

    group('Actions', () {
      testWidgets(
        'désactive les actions payantes lorsque le montant est nul',
        (tester) async {
          var scanCount = 0;
          var shareCount = 0;
          var p2pCount = 0;

          await tester.pumpWidget(
            createTestWidget(
              amount: '0',
              onScanQr: () => scanCount++,
              onShareInvoice: () => shareCount++,
              onSendMoneyP2P: () => p2pCount++,
            ),
          );

          await tester.tap(find.text('Scanner'));
          await tester.tap(find.text('Partager'));
          await tester.tap(find.text("Envoi d'argent"));
          await tester.pump();

          expect(scanCount, 1);

          expect(shareCount, 0);

          expect(p2pCount, 0);
        },
      );

      testWidgets(
        'permet d afficher le QR marchand sans montant',
        (tester) async {
          var qrCount = 0;

          await tester.pumpWidget(
            createTestWidget(
              amount: '0',
              onShowMyQr: () => qrCount++,
            ),
          );

          await tester.tap(find.text('Mon QR'));
          await tester.pump();

          expect(qrCount, 1);
        },
      );

      testWidgets(
        'déclenche les actions lorsque le montant est valide',
        (tester) async {
          var scanCount = 0;
          var shareCount = 0;
          var p2pCount = 0;

          await tester.pumpWidget(
            createTestWidget(
              amount: '2500',
              onScanQr: () => scanCount++,
              onShareInvoice: () => shareCount++,
              onSendMoneyP2P: () => p2pCount++,
            ),
          );

          await tester.tap(find.text('Scanner'));
          await tester.tap(find.text('Partager'));
          await tester.tap(find.text("Envoi d'argent"));
          await tester.pump();

          expect(scanCount, 1);
          expect(shareCount, 1);
          expect(p2pCount, 1);
        },
      );

      testWidgets(
        'désactive les actions payantes lorsque le montant est négatif',
        (tester) async {
          var scanCount = 0;
          var shareCount = 0;
          var p2pCount = 0;

          await tester.pumpWidget(
            createTestWidget(
              amount: '-500',
              onScanQr: () => scanCount++,
              onShareInvoice: () => shareCount++,
              onSendMoneyP2P: () => p2pCount++,
            ),
          );

          await tester.tap(find.text('Scanner'));
          await tester.tap(find.text('Partager'));
          await tester.tap(find.text("Envoi d'argent"));
          await tester.pump();

          expect(scanCount, 1);

          expect(shareCount, 0);

          expect(p2pCount, 0);
        },
      );

      testWidgets(
        'désactive les actions payantes lorsque le montant est invalide',
        (tester) async {
          var scanCount = 0;
          var shareCount = 0;
          var p2pCount = 0;

          await tester.pumpWidget(
            createTestWidget(
              amount: 'montant-invalide',
              onScanQr: () => scanCount++,
              onShareInvoice: () => shareCount++,
              onSendMoneyP2P: () => p2pCount++,
            ),
          );

          await tester.tap(find.text('Scanner'));
          await tester.tap(find.text('Partager'));
          await tester.tap(find.text("Envoi d'argent"));
          await tester.pump();

          expect(scanCount, 1);

          expect(shareCount, 0);

          expect(p2pCount, 0);
        },
      );

      testWidgets(
        'désactive les boutons d action pendant le chargement',
        (tester) async {
          var scanCount = 0;
          var qrCount = 0;
          var shareCount = 0;
          var p2pCount = 0;

          await tester.pumpWidget(
            createTestWidget(
              amount: '2500',
              isLoading: true,
              onScanQr: () => scanCount++,
              onShowMyQr: () => qrCount++,
              onShareInvoice: () => shareCount++,
              onSendMoneyP2P: () => p2pCount++,
            ),
          );

          await tester.tap(find.text('Scanner'));
          await tester.tap(find.text('Mon QR'));
          await tester.tap(find.text('Partager'));
          await tester.tap(find.text("Envoi d'argent"));
          await tester.pump();

          expect(scanCount, 0);
          expect(qrCount, 0);
          expect(shareCount, 0);
          expect(p2pCount, 0);
        },
      );
    });

    group('Thème et adaptation', () {
      testWidgets(
        'affiche correctement le thème sombre',
        (tester) async {
          await tester.pumpWidget(
            createTestWidget(
              amount: '1000',
              isDark: true,
            ),
          );

          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Material && widget.color == const Color(0xFF0F172A),
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'affiche correctement le thème clair',
        (tester) async {
          await tester.pumpWidget(
            createTestWidget(
              amount: '1000',
              isDark: false,
            ),
          );

          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Material && widget.color == const Color(0xFFF8F9FA),
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'ne provoque pas de débordement sur un petit écran',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            createTestWidget(
              amount: '123456789',
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.text('MONTANT DE LA TRANSACTION'), findsOneWidget);
          expect(find.text('Scanner'), findsOneWidget);
        },
      );
    });
  });
}
