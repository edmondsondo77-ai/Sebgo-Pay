/// Construit le message de confirmation des demandes de transfert P2P.
class TerminalP2pMessageBuilder {
  const TerminalP2pMessageBuilder();

  String _displayStatus(String status) {
    switch (status.trim().toUpperCase()) {
      case 'PENDING':
        return 'Demande enregistrée';
      default:
        return 'Statut à vérifier';
    }
  }

  String buildMessage({
    required double amount,
    required String countryName,
    required String status,
  }) {
    final displayStatus = _displayStatus(status);

    return 'Demande de transfert de $amount XOF vers '
        '$countryName enregistrée. '
        'Statut : $displayStatus. '
        'Le transfert reste à exécuter et à confirmer.';
  }
}
