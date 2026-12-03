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
      // Fond noir pour une intégration visuelle fluide avec le flux caméra plein écran
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Couche 1 (Arrière-plan) : Flux vidéo en direct de la caméra
          MobileScanner(
            controller: _scannerController,
            onDetect: _onDetect,
          ),

          // Couche 2 (Centre) : Viseur graphique guidant l'utilisateur pour aligner le QR code
          Center(
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                border: Border.all(
                  color: const Color(0xFF0061FF), // Bleu signature SebGo Pay
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),

          // Couche 3 (Haut-Gauche) : Bouton de retour sécurisé dans la zone visible (SafeArea)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.topLeft,
                child: CircleAvatar(
                  backgroundColor: Colors
                      .black54, // Fond semi-transparent pour la lisibilité
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                    ),
                    // Ferme simplement l'écran sans renvoyer de résultat (retourne null)
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ),
          ),

          // Couche 4 (Bas) : Instruction textuelle claire pour accompagner l'utilisateur
          const Positioned(
            bottom: 60,
            left: 32,
            right: 32,
            child: Text(
              'Scannez le QR personnel du commerçant',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
