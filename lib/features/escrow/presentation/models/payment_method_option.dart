import 'package:material_ui/material_ui.dart';

/// Configuration d'affichage d'un moyen de paiement activé.
///
/// Cette classe ne constitue pas une preuve d'activation côté serveur.
/// La liste fournie au widget doit être limitée aux méthodes réellement
/// prises en charge par le backend.
class PaymentMethodOption {
  final String countryCode;
  final String id;
  final String name;
  final String subtitle;
  final IconData icon;
  final Color color;

  const PaymentMethodOption({
    required this.countryCode,
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}
