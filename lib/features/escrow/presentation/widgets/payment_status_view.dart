import 'package:material_ui/material_ui.dart';

import '../../domain/entities/payment_attempt_entity.dart';
import '../../domain/entities/payment_attempt_status.dart';

/// Présentation de l'état d'une tentative de paiement.
///
/// Responsabilité : afficher le statut transmis par le contrôleur.
///
/// Important : ce widget ne déduit jamais la réussite d'un paiement
/// à partir de la simple création d'une tentative.
class PaymentStatusView extends StatelessWidget {
  final PaymentAttemptEntity attempt;

  const PaymentStatusView({
    super.key,
    required this.attempt,
  });

  @override
  Widget build(BuildContext context) {
    final presentation = _presentationFor(attempt.status);

    // Évite d'afficher des chaînes vides.
    final message = attempt.message?.trim();
    final reference = attempt.reference?.trim();

    final displayedMessage = message != null && message.isNotEmpty
        ? message
        : presentation.description;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: presentation.backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: presentation.borderColor,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            presentation.icon,
            color: presentation.foregroundColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  presentation.title,
                  style: TextStyle(
                    color: presentation.foregroundColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  displayedMessage,
                  style: TextStyle(
                    color: presentation.foregroundColor,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),

                // La référence est affichée uniquement si elle existe.
                if (reference != null && reference.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Référence : $reference',
                    style: TextStyle(
                      color: presentation.foregroundColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Associe chaque statut à sa présentation visuelle.
  _PaymentStatusPresentation _presentationFor(
    PaymentAttemptStatus status,
  ) {
    switch (status) {
      case PaymentAttemptStatus.creating:
        return const _PaymentStatusPresentation(
          title: 'Création de la demande',
          description: 'La demande de paiement est en cours de préparation.',
          icon: Icons.sync_rounded,
          foregroundColor: Color(0xFF1D4ED8),
          backgroundColor: Color(0xFFEFF6FF),
          borderColor: Color(0xFFBFDBFE),
        );

      case PaymentAttemptStatus.pending:
        return const _PaymentStatusPresentation(
          title: 'Paiement en attente de confirmation',
          description:
              'Votre demande a été transmise. Le paiement sera confirmé '
              'après vérification par le serveur.',
          icon: Icons.hourglass_top_rounded,
          foregroundColor: Color(0xFF92400E),
          backgroundColor: Color(0xFFFFF7ED),
          borderColor: Color(0xFFFED7AA),
        );

      case PaymentAttemptStatus.succeeded:
        return const _PaymentStatusPresentation(
          title: 'Paiement confirmé',
          description: 'Le serveur a confirmé la réussite du paiement.',
          icon: Icons.check_circle_outline_rounded,
          foregroundColor: Color(0xFF166534),
          backgroundColor: Color(0xFFF0FDF4),
          borderColor: Color(0xFFBBF7D0),
        );

      case PaymentAttemptStatus.failed:
        return const _PaymentStatusPresentation(
          title: 'Paiement échoué',
          description: 'Le prestataire a signalé un échec du paiement.',
          icon: Icons.error_outline_rounded,
          foregroundColor: Color(0xFF991B1B),
          backgroundColor: Color(0xFFFEF2F2),
          borderColor: Color(0xFFFECACA),
        );

      case PaymentAttemptStatus.expired:
        return const _PaymentStatusPresentation(
          title: 'Tentative expirée',
          description: 'Cette tentative de paiement a expiré.',
          icon: Icons.timer_off_outlined,
          foregroundColor: Color(0xFF7C2D12),
          backgroundColor: Color(0xFFFFF7ED),
          borderColor: Color(0xFFFED7AA),
        );

      case PaymentAttemptStatus.unknown:
        return const _PaymentStatusPresentation(
          title: 'Statut à vérifier',
          description: 'Le statut reçu ne peut pas être interprété. '
              'Veuillez attendre la vérification du serveur.',
          icon: Icons.help_outline_rounded,
          foregroundColor: Color(0xFF374151),
          backgroundColor: Color(0xFFF3F4F6),
          borderColor: Color(0xFFD1D5DB),
        );
    }
  }
}

/// Données de présentation d'un statut de paiement.
///
/// Cette classe est privée au fichier : elle ne concerne
/// que l'affichage du widget PaymentStatusView.
class _PaymentStatusPresentation {
  final String title;
  final String description;
  final IconData icon;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;

  const _PaymentStatusPresentation({
    required this.title,
    required this.description,
    required this.icon,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
  });
}
