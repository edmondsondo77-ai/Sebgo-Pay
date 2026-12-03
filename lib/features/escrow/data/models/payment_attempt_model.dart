import '../../domain/entities/payment_attempt_entity.dart';
import '../../domain/entities/payment_attempt_status.dart';

/// Modèle Data chargé de convertir la réponse JSON
/// de l'Edge Function en entité métier.
class PaymentAttemptModel extends PaymentAttemptEntity {
  const PaymentAttemptModel({
    required super.status,
    super.reference,
    super.providerTransactionId,
    super.redirectUrl,
    super.expiresAt,
    required super.paymentMethod,
    required super.country,
    super.message,
  });

  factory PaymentAttemptModel.fromMap(Map<String, dynamic> map) {
    final rawExpiresAt = map['expires_at'];

    final expiresAt = rawExpiresAt == null
        ? null
        : DateTime.tryParse(rawExpiresAt.toString());

    if (rawExpiresAt != null && expiresAt == null) {
      throw const FormatException(
        'Date d’expiration de la tentative invalide.',
      );
    }

    final statusValue = map['status'];

    if (statusValue == null || statusValue.toString().trim().isEmpty) {
      throw const FormatException(
        'Statut de la tentative absent de la réponse serveur.',
      );
    }

    final status = PaymentAttemptStatus.fromValue(
      statusValue.toString(),
    );

    return PaymentAttemptModel(
      status: status,
      reference: _readOptionalString(map['reference']),
      providerTransactionId: _readOptionalString(
        map['provider_transaction_id'],
      ),
      redirectUrl: _readOptionalString(map['redirect_url']),
      expiresAt: expiresAt,
      paymentMethod: _readOptionalString(map['payment_method']) ?? '',
      country: _readOptionalString(map['country']) ?? '',
      message: _readOptionalString(map['message']),
    );
  }

  static String? _readOptionalString(dynamic value) {
    if (value == null) return null;

    final result = value.toString().trim();
    return result.isEmpty ? null : result;
  }
}
