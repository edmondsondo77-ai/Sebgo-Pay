import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mobile_scanner/src/mobile_scanner_view_attributes.dart';
import 'package:mobile_scanner/src/objects/start_options.dart';
import 'package:sebgo_pay/features/terminal/presentation/screens/qr_scanner_screen.dart';

class FakeMobileScannerPlatform extends MobileScannerPlatform {
  final StreamController<BarcodeCapture?> _barcodes =
      StreamController<BarcodeCapture?>.broadcast();

  final StreamController<TorchState> _torchStates =
      StreamController<TorchState>.broadcast();

  final StreamController<double> _zoomStates =
      StreamController<double>.broadcast();

  int startCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;

  bool _disposed = false;

  @override
  Stream<BarcodeCapture?> get barcodesStream => _barcodes.stream;

  @override
  Stream<TorchState> get torchStateStream => _torchStates.stream;

  @override
  Stream<double> get zoomScaleStateStream => _zoomStates.stream;

  @override
  Future<MobileScannerViewAttributes> start(
    StartOptions startOptions,
  ) async {
    startCalls++;

    return const MobileScannerViewAttributes(
      currentTorchMode: TorchState.unavailable,
      numberOfCameras: 1,
      size: Size(640, 480),
    );
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Widget buildCameraView() => const SizedBox.shrink();

  @override
  Future<BarcodeCapture?> analyzeImage(String path) async => null;

  @override
  Future<void> resetZoomScale() async {}

  @override
  Future<void> setZoomScale(double zoomScale) async {}

  @override
  Future<void> toggleTorch() async {}

  @override
  Future<void> updateScanWindow(Rect? window) async {}

  @override
  Future<void> dispose() async {
    disposeCalls++;

    if (_disposed) return;
    _disposed = true;

    await _barcodes.close();
    await _torchStates.close();
    await _zoomStates.close();
  }
}

void main() {
  late FakeMobileScannerPlatform fakePlatform;
  late MobileScannerPlatform previousPlatform;

  const merchantId = '123e4567-e89b-42d3-a456-426614174000';

  setUp(() {
    previousPlatform = MobileScannerPlatform.instance;
    fakePlatform = FakeMobileScannerPlatform();

    MobileScannerPlatform.instance = fakePlatform;
  });

  tearDown(() {
    MobileScannerPlatform.instance = previousPlatform;
  });

  Future<void> openScanner(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push<String>(
                    MaterialPageRoute<String>(
                      builder: (_) => const QrScannerScreen(),
                    ),
                  );
                },
                child: const Text('Ouvrir scanner'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Ouvrir scanner'));
    await tester.pumpAndSettle();
  }

  Future<void> detect(
    WidgetTester tester,
    String? rawValue,
  ) async {
    final scanner = tester.widget<MobileScanner>(
      find.byType(MobileScanner),
    );

    scanner.onDetect!(
      BarcodeCapture(
        barcodes: [
          Barcode(rawValue: rawValue),
        ],
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('affiche le scanner et son instruction', (tester) async {
    await openScanner(tester);

    expect(find.byType(MobileScanner), findsOneWidget);
    expect(
      find.textContaining('Scannez le QR personnel'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
  });

  testWidgets('le bouton retour ferme le scanner', (tester) async {
    await openScanner(tester);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();

    expect(find.text('Ouvrir scanner'), findsOneWidget);
    expect(find.byType(MobileScanner), findsNothing);
  });

  testWidgets('rejette une capture sans code', (tester) async {
    await openScanner(tester);

    final scanner = tester.widget<MobileScanner>(
      find.byType(MobileScanner),
    );

    scanner.onDetect!(const BarcodeCapture());

    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.text('QR non reconnu. Scannez un QR marchand SebGo Pay.'),
      findsOneWidget,
    );
  });

  testWidgets('rejette les QR codes non conformes', (tester) async {
    await openScanner(tester);

    final invalidCodes = <String?>[
      null,
      '',
      '   ',
      'https://merchant?merchant_id=$merchantId&version=1',
      'sebgo://customer?merchant_id=$merchantId&version=1',
      'sebgo://merchant?version=1',
      'sebgo://merchant?merchant_id=$merchantId&version=2',
      'sebgo://merchant?merchant_id=identifiant-invalide&version=1',
    ];

    for (final code in invalidCodes) {
      await detect(tester, code);

      expect(
        find.text('QR non reconnu. Scannez un QR marchand SebGo Pay.'),
        findsOneWidget,
        reason:
            'Le QR invalide devrait ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Âªtre rejetÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â© : $code',
      );
    }

    expect(find.byType(MobileScanner), findsOneWidget);
  });

  testWidgets('accepte un QR marchand valide et retourne son identifiant',
      (tester) async {
    String? returnedMerchantId;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                returnedMerchantId = await Navigator.of(context).push<String>(
                  MaterialPageRoute<String>(
                    builder: (_) => const QrScannerScreen(),
                  ),
                );
              },
              child: const Text('Ouvrir scanner'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Ouvrir scanner'));
    await tester.pumpAndSettle();

    await detect(
      tester,
      'sebgo://merchant?merchant_id=$merchantId&version=1',
    );

    expect(returnedMerchantId, merchantId);
    expect(fakePlatform.stopCalls, greaterThanOrEqualTo(1));
  });

  testWidgets(
      'ignore les dÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â©tections aprÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¨s le premier QR valide',
      (tester) async {
    await openScanner(tester);

    final scanner = tester.widget<MobileScanner>(
      find.byType(MobileScanner),
    );

    const capture = BarcodeCapture(
      barcodes: [
        Barcode(
          rawValue: 'sebgo://merchant?merchant_id=$merchantId&version=1',
        ),
      ],
    );

    scanner.onDetect!(capture);
    scanner.onDetect!(capture);

    await tester.pumpAndSettle();

    expect(fakePlatform.stopCalls, greaterThanOrEqualTo(1));
    expect(find.byType(MobileScanner), findsNothing);
  });
}
