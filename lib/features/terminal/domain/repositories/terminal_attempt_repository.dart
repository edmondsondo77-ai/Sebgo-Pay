import '../entities/terminal_transaction_attempt.dart';

/// Contrat de persistance des tentatives de transaction Terminal.
///
/// L'implémentation concrète appartient à la couche Data.
abstract class TerminalAttemptRepository {
  /// Récupère la tentative enregistrée pour un marchand.
  Future<TerminalTransactionAttempt?> getAttempt(String merchantId);

  /// Enregistre ou met à jour une tentative.
  Future<void> saveAttempt(TerminalTransactionAttempt attempt);

  /// Supprime la tentative après résolution définitive.
  Future<void> clearAttempt(String merchantId);
}
