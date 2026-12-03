import 'escrow_status.dart';

/// Représentation métier complète d'un dossier Escrow.
///
/// Cette entité est destinée aux traitements internes de SebGo Pay.
/// Elle ne doit pas être utilisée directement pour construire une réponse
/// publique destinée à un payeur.
class EscrowEntity {
  final String id;
  final String paymentToken;

  /// Montant initial demandé par le marchand.
  ///
  /// TODO financier : remplacer double par une représentation décimale
  /// exacte ou un montant en unités monétaires mineures, après définition
  /// des règles de précision par devise.
  final double amount;

  final String currency;
  final String merchantId;

  /// Informations renseignées pendant le parcours de paiement.
  final String? buyerPhone;
  final String? buyerCountry;
  final double? paidAmount;
  final String? paidCurrency;
  final String? paymentChannel;

  final EscrowStatus status;
  final DateTime createdAt;

  const EscrowEntity({
    required this.id,
    required this.paymentToken,
    required this.amount,
    required this.currency,
    required this.merchantId,
    required this.createdAt,
    this.buyerPhone,
    this.buyerCountry,
    this.paidAmount,
    this.paidCurrency,
    this.paymentChannel,
    this.status = EscrowStatus.pending,
  });
}
