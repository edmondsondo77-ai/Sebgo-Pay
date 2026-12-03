import 'escrow_status.dart';

/// Représentation métier d'une facture Escrow consultable publiquement.
///
/// Cette entité ne contient volontairement aucune donnée privée de l'acheteur
/// ou du marchand.
///
/// Les informations exposées doivent également être limitées côté serveur :
/// cette entité ne constitue pas, à elle seule, une protection de sécurité.
class PublicEscrowEntity {
  final String id;
  final String paymentToken;
  final double amount;
  final String currency;
  final EscrowStatus status;
  final String actionType;
  final String? channel;
  final DateTime? createdAt;

  const PublicEscrowEntity({
    required this.id,
    required this.paymentToken,
    required this.amount,
    required this.currency,
    required this.status,
    required this.actionType,
    this.channel,
    this.createdAt,
  });

  /// Une facture publique est payable uniquement lorsqu'elle est en attente.
  ///
  /// La validation définitive doit toujours être effectuée côté serveur,
  /// au moment de l'initiation du paiement.
  bool get canBePaid => status == EscrowStatus.pending;

  bool get isCompleted => status == EscrowStatus.completed;
}
