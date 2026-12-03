/// Construit le message et le sujet des factures SebGo Pay.
class TerminalInvoiceMessageBuilder {
  const TerminalInvoiceMessageBuilder();

  static const String _paymentBaseUrl = 'https://sebgo-pay-web.pages.dev/pay/';

  String _displayStatus(String status) {
    switch (status.trim().toUpperCase()) {
      case 'PENDING':
        return 'En attente de paiement';
      case 'SUCCESS':
        return 'Paiement confirmé';
      default:
        return 'Statut à vérifier';
    }
  }

  String buildMessage({
    required double amount,
    required String status,
    required String paymentToken,
  }) {
    final paymentUrl = '$_paymentBaseUrl$paymentToken';
    final displayStatus = _displayStatus(status);

    return '🧾 *Facture SebGo Pay*\n\n'
        'Montant : $amount XOF\n'
        'Statut : $displayStatus\n\n'
        'Consultez votre facture et poursuivez le paiement :\n'
        '$paymentUrl\n\n'
        'Merci pour votre confiance ! 🇧🇫';
  }

  String buildSubject(double amount) {
    return 'Facture SebGo Pay - $amount XOF';
  }
}
