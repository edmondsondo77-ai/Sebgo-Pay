import '../entities/public_escrow_entity.dart';
import '../entities/payment_attempt_entity.dart';

/// Contrat métier du parcours public de paiement Escrow.
///
/// Cette interface ne dépend ni de Supabase, ni de Flutter,
/// ni du protocole HTTP.
///
/// Elle expose uniquement les opérations nécessaires au payeur public.
abstract class EscrowRepository {
  /// Récupère les informations publiques d'une facture à partir
  /// de son jeton de paiement.
  Future<PublicEscrowEntity> getPublicEscrow(String paymentToken);

  /// Demande la création d'une tentative de paiement.
  ///
  /// Le retour PENDING signifie que la demande a été acceptée
  /// et reste en attente de confirmation du prestataire.
  Future<PaymentAttemptEntity> initiatePayment({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  });
}
