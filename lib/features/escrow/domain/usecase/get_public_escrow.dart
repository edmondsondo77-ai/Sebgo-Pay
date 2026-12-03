import '../entities/public_escrow_entity.dart';
import '../repositories/escrow_repository.dart';

/// Récupère une facture accessible publiquement.
class GetPublicEscrow {
  final EscrowRepository repository;

  const GetPublicEscrow(this.repository);

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  static final RegExp _hexTokenPattern = RegExp(
    r'^[0-9a-f]{32}$',
    caseSensitive: false,
  );

  Future<PublicEscrowEntity> call(String paymentToken) {
    final token = paymentToken.trim();

    if (token.isEmpty) {
      throw ArgumentError(
        'Le jeton de paiement est obligatoire.',
      );
    }

    final isValidToken =
        _uuidPattern.hasMatch(token) || _hexTokenPattern.hasMatch(token);

    if (!isValidToken) {
      throw ArgumentError(
        'Le format du jeton de paiement est invalide.',
      );
    }

    return repository.getPublicEscrow(token);
  }
}
