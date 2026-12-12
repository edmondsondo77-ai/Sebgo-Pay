// Importation de la bibliothèque d'interface utilisateur Material Design
import 'package:material_ui/material_ui.dart';
// Importation du package permettant d'utiliser la caméra et de décoder les QR codes en temps réel
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:sebgo_pay/features/terminal/domain/services/merchant_qr_parser.dart';

/// **Écran de numérisation de QR Code Marchand (SebGo Pay)**
///
/// Cet écran active la caméra de l'appareil pour détecter, analyser et valider
/// le QR code personnel d'un commerçant. Une fois un QR code conforme scanné,
/// l'écran se ferme automatiquement et renvoie l'identifiant unique (`merchantId`)
/// à l'écran appelant pour initier la transaction.
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({
    super.key,
    this.qrParser = const MerchantQrParser(),
  });

  final MerchantQrParser qrParser;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

/// État interne gérant le cycle de vie de la caméra et la validation des données scannées.
class _QrScannerScreenState extends State<QrScannerScreen> {
  /// Contrôleur principal pilotant le flux vidéo de la caméra et la détection des codes-barres.
  final MobileScannerController _scannerController = MobileScannerController();

  /// Verrou de sécurité empêchant le traitement multiple d'un même QR code
  /// (la caméra détectant plusieurs dizaines d'images par seconde).
  bool _isScanned = false;

  @override
  void dispose() {
    // Libération impérative des ressources matérielles de la caméra à la fermeture de l'écran
    // afin d'éviter toute fuite de mémoire ou blocage de l'appareil photo.
    _scannerController.dispose();
    super.dispose();
  }

  /// **Fonction de rappel (Callback) déclenchée à chaque détection de code par la caméra**
  ///
  /// Paramètre [capture] : contient la liste brute des codes-barres/QR détectés dans l'image courante.
  ///
  /// Protocole de validation strict :
  /// 1. Vérifie que le texte n'est pas vide et peut être analysé comme une URI valide.
  /// 2. Vérifie le schéma et l'hôte attendus (`sebgo://merchant`).
  /// 3. Extrait et contrôle la présence des paramètres `merchant_id` et `version=1`.
  /// 4. Valide que `merchant_id` respecte strictement le format standard UUID (v1 à v8).
  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isScanned) return;

    for (final barcode in capture.barcodes) {
      final qrData = widget.qrParser.parse(barcode.rawValue);

      if (qrData == null) continue;

      // Verrouiller immédiatement pour éviter les doubles traitements.
      _isScanned = true;

      // Une erreur d'arrêt caméra ne doit pas empêcher
      // le retour d'un QR marchand déjà validé.
      try {
        await _scannerController.stop();
      } catch (_) {
        // La navigation reste possible si l'arrêt caméra échoue.
      }

      if (!mounted) return;

      Navigator.pop(context, qrData.merchantId);
      return;
    }

    if (mounted && !_isScanned) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'QR non reconnu. Scannez un QR marchand SebGo Pay.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Flux vidéo de la caméra.
          MobileScanner(
            controller: _scannerController,
            onDetect: _onDetect,
          ),

          // Assombrit légèrement les zones extérieures au viseur.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.62),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.78),
                    ],
                    stops: const [0.0, 0.25, 0.58, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Viseur central adaptatif.
          Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final frameSize = constraints.maxWidth < 360 ? 240.0 : 270.0;

                return Container(
                  width: frameSize,
                  height: frameSize,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: const Color(0xFF0061FF),
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0061FF).withValues(alpha: 0.22),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.qr_code_scanner_rounded,
                      color: Colors.white70,
                      size: 52,
                    ),
                  ),
                );
              },
            ),
          ),

          // En-tête et navigation.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 20, 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: Colors.white.withValues(alpha: 0.13),
                      child: IconButton(
                        tooltip: 'Retour',
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: 19,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scanner un QR marchand',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Paiement sécurisé avec SebGo Pay',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Instructions de scan.
          Positioned(
            left: 20,
            right: 20,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827).withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.qr_code_2_rounded,
                        color: Color(0xFF0061FF),
                        size: 30,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Scannez le QR personnel du commerçant',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Placez le QR code dans le cadre pour le détecter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
