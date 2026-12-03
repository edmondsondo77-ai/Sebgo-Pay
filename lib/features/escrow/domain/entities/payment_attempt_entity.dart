import 'payment_attempt_status.dart';

/// Représente une tentative de paiement dans le domaine métier.
///
/// Une tentative de paiement est distincte de l'Escrow :
/// elle peut échouer ou expirer sans que la facture soit définitivement
/// réglée ou supprimée.
class PaymentAttemptEntity {
  final PaymentAttemptStatus status;
  final String? reference;
  final String? providerTransactionId;
  final String? redirectUrl;
  final DateTime? expiresAt;
  final String paymentMethod;
  final String country;
  final String? message;

  const PaymentAttemptEntity({
    required this.status,
    this.reference,
    this.providerTransactionId,
    this.redirectUrl,
    this.expiresAt,
    required this.paymentMethod,
    required this.country,
    this.message,
  });

  bool get isPending => status == PaymentAttemptStatus.pending;

  bool get isSucceeded => status == PaymentAttemptStatus.succeeded;

  bool get isFailed => status == PaymentAttemptStatus.failed;

  bool get isExpired => status == PaymentAttemptStatus.expired;

  bool get hasRedirectUrl =>
      redirectUrl != null && redirectUrl!.trim().isNotEmpty;
}
