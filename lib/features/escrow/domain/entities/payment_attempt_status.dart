/// États métier d'une tentative de paiement.
///
/// Les valeurs correspondent au cycle de vie utilisé par le backend.
enum PaymentAttemptStatus {
  creating,
  pending,
  succeeded,
  failed,
  expired,
  unknown;

  static PaymentAttemptStatus fromValue(String? value) {
    switch (value?.trim().toUpperCase()) {
      case 'CREATING':
        return PaymentAttemptStatus.creating;

      case 'PENDING':
        return PaymentAttemptStatus.pending;

      // Le backend utilise SUCCESS dans sa réponse.
      // SUCCEEDED reste accepté pour la compatibilité.
      case 'SUCCESS':
      case 'SUCCEEDED':
        return PaymentAttemptStatus.succeeded;

      case 'FAILED':
        return PaymentAttemptStatus.failed;

      case 'EXPIRED':
        return PaymentAttemptStatus.expired;

      default:
        return PaymentAttemptStatus.unknown;
    }
  }

  String get databaseValue => name.toUpperCase();

  bool get isFinal =>
      this == PaymentAttemptStatus.succeeded ||
      this == PaymentAttemptStatus.failed ||
      this == PaymentAttemptStatus.expired;
}
