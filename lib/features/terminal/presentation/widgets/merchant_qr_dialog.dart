import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

class MerchantQrDialog extends StatelessWidget {
  final String data;

  const MerchantQrDialog({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Mon QR marchand'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Présentez ce QR code au client pour qu'il "
            'puisse le scanner et saisir le montant.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 220,
            height: 220,
            child: QrImageView(
              data: data,
              version: QrVersions.auto,
              size: 220,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Paiement de proximité SebGo Pay',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}
