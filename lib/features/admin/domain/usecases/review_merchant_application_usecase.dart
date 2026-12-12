import 'package:sebgo_pay/features/admin/domain/repositories/admin_repository.dart';

class ReviewMerchantApplicationUseCase {
  final AdminRepository repository;

  const ReviewMerchantApplicationUseCase(this.repository);

  Future<void> call({
    required String requestId,
    required String decision,
    String? rejectionReason,
  }) {
    final normalizedDecision = decision.trim().toUpperCase();

    if (normalizedDecision != 'APPROVED' && normalizedDecision != 'REJECTED') {
      throw ArgumentError('Décision administrative invalide.');
    }

    if (normalizedDecision == 'REJECTED' &&
        (rejectionReason == null || rejectionReason.trim().isEmpty)) {
      throw ArgumentError(
        'Un motif est obligatoire pour rejeter une demande.',
      );
    }

    if (requestId.trim().isEmpty) {
      throw ArgumentError('Identifiant de demande invalide.');
    }

    return repository.reviewMerchantApplication(
      requestId: requestId,
      decision: normalizedDecision,
      rejectionReason: rejectionReason?.trim(),
    );
  }
}
