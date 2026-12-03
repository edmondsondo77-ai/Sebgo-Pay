import '../../domain/entities/escrow_status.dart';
import '../../domain/entities/public_escrow_entity.dart';

/// Modèle Data représentant la réponse de l'Edge Function
/// get-public-escrow.
///
/// Il transforme le JSON serveur en entité métier publique.
class EscrowModel extends PublicEscrowEntity {
  const EscrowModel({
    required super.id,
    required super.paymentToken,
    required super.amount,
    required super.currency,
    required super.status,
    required super.actionType,
    super.channel,
    super.createdAt,
  });

  factory EscrowModel.fromMap(Map<String, dynamic> map) {
    final id = map['id']?.toString().trim() ?? '';
    final paymentToken = map['payment_token']?.toString().trim() ?? '';
    final currency = map['currency']?.toString().trim().toUpperCase() ?? '';
    final actionType = map['action_type']?.toString().trim() ?? '';

    final rawAmount = map['amount'];
    final amount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '');

    if (id.isEmpty) {
      throw const FormatException(
        'Identifiant de facture absent de la réponse serveur.',
      );
    }

    if (paymentToken.isEmpty) {
      throw const FormatException(
        'Jeton de paiement absent de la réponse serveur.',
      );
    }

    if (amount == null || !amount.isFinite || amount <= 0) {
      throw const FormatException(
        'Montant de facture invalide.',
      );
    }

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
      throw const FormatException(
        'Code devise invalide.',
      );
    }

    if (actionType.isEmpty) {
      throw const FormatException(
        'Type d’action absent de la réponse serveur.',
      );
    }

    final rawCreatedAt = map['created_at'];
    final createdAt = rawCreatedAt == null
        ? null
        : DateTime.tryParse(rawCreatedAt.toString());

    if (rawCreatedAt != null && createdAt == null) {
      throw const FormatException(
        'Date de création de facture invalide.',
      );
    }

    return EscrowModel(
      id: id,
      paymentToken: paymentToken,
      amount: amount,
      currency: currency,
      status: EscrowStatus.fromValue(
        map['status']?.toString(),
      ),
      actionType: actionType,
      channel: map['channel']?.toString(),
      createdAt: createdAt,
    );
  }
}
