import 'package:supabase_flutter/supabase_flutter.dart';

/// Source de données distante pour les paiements Paxity.
///
/// Les communications avec Paxity passent exclusivement
/// par l'Edge Function sécurisée paxity-proxy.
class PaxityRemoteDataSource {
  final SupabaseClient supabaseClient;

  const PaxityRemoteDataSource({
    required this.supabaseClient,
  });

  /// Crée une transaction de paiement via Paxity.
  ///
  /// Retourne les données JSON renvoyées par le serveur.
  Future<Map<String, dynamic>> createPaymentTransaction({
    required double amount,
    required String currency,
    required String description,
  }) async {
    // 1. Validation du montant.
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError(
        'Le montant du paiement doit être positif et valide.',
      );
    }

    // 2. Normalisation et validation de la devise.
    final normalizedCurrency = currency.trim().toUpperCase();

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(normalizedCurrency)) {
      throw ArgumentError(
        'Le code devise doit contenir exactement trois lettres.',
      );
    }

    // 3. Validation de la description.
    final normalizedDescription = description.trim();

    if (normalizedDescription.isEmpty || normalizedDescription.length > 200) {
      throw ArgumentError(
        'La description doit contenir entre 1 et 200 caractères.',
      );
    }

    // 4. Vérification de la session utilisateur.
    final session = supabaseClient.auth.currentSession;

    if (session == null || session.accessToken.isEmpty) {
      throw StateError(
        'Session SebGo Pay expirée ou inexistante. '
        'Veuillez vous reconnecter.',
      );
    }

    // 5. Appel de l'Edge Function Paxity.
    try {
      final response = await supabaseClient.functions.invoke(
        'paxity-proxy',
        body: {
          'amount': amount,
          'currency': normalizedCurrency,
          'description': normalizedDescription,
        },
      );

      // 6. Vérification du statut HTTP.
      if (response.status != 200 && response.status != 201) {
        throw StateError(
          'Erreur lors de la demande de paiement '
          '(${response.status}) : ${response.data}',
        );
      }

      // 7. Vérification du format de la réponse.
      final data = response.data;

      if (data is! Map) {
        throw const FormatException(
          'Réponse Paxity invalide : un objet JSON était attendu.',
        );
      }

      return Map<String, dynamic>.from(data);
    } on FunctionException catch (e) {
      throw Exception(
        'Erreur Edge Function Paxity '
        '(${e.status}) : ${e.details}',
      );
    }
  }
}
