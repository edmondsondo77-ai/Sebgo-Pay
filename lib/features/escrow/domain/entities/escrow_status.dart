/// Statuts métier possibles d'un escrow.
///
/// Cette énumération est partagée par les entités internes et publiques.
/// Elle ne doit être déclarée dans aucun autre fichier.
enum EscrowStatus {
  pending,
  locked,
  completed,
  disputed,
  released,
  refunded,
  unknown;

  /// Convertit un statut provenant de la base ou d'une API.
  ///
  /// Un statut inconnu reste explicitement inconnu :
  /// il ne doit jamais être assimilé à un paiement autorisé.
  static EscrowStatus fromValue(String? value) {
    switch (value?.trim().toUpperCase()) {
      case 'PENDING':
        return EscrowStatus.pending;
      case 'LOCKED':
        return EscrowStatus.locked;
      case 'COMPLETED':
        return EscrowStatus.completed;
      case 'DISPUTED':
        return EscrowStatus.disputed;
      case 'RELEASED':
        return EscrowStatus.released;
      case 'REFUNDED':
        return EscrowStatus.refunded;
      default:
        return EscrowStatus.unknown;
    }
  }

  String get databaseValue => name.toUpperCase();
}
