import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';

/// Accès distant au module Escrow.
///
/// Responsabilités :
/// - communiquer avec les Edge Functions Supabase ;
/// - transmettre les paramètres nécessaires ;
/// - contrôler les réponses HTTP ;
/// - extraire les codes d'erreur du serveur ;
/// - valider la structure des réponses JSON ;
/// - convertir les erreurs techniques en exceptions applicatives.
///
/// Cette classe ne contient aucune règle métier.
class EscrowRemoteDataSource {
  final SupabaseClient client;

  const EscrowRemoteDataSource(this.client);

  /// Convertit une Map en Map<String, dynamic>.
  ///
  /// Retourne null si la structure reçue est invalide.
  Map<String, dynamic>? _toStringKeyedMap(dynamic data) {
    if (data is! Map) return null;

    final result = <String, dynamic>{};

    for (final entry in data.entries) {
      if (entry.key is! String) {
        return null;
      }

      result[entry.key as String] = entry.value;
    }

    return result;
  }

  /// Extrait un code d'erreur exploitable depuis une réponse serveur.
  ///
  /// Prend en charge :
  /// - {code: "INVALID_TOKEN"}
  /// - {error: "INVALID_TOKEN"}
  /// - {error: {code: "INVALID_TOKEN"}}
  String? _extractErrorCode(dynamic data) {
    final payload = _toStringKeyedMap(data);

    if (payload == null) return null;

    final directCode = payload['code'];

    if (directCode != null && directCode.toString().trim().isNotEmpty) {
      return directCode.toString().trim().toUpperCase();
    }

    final error = payload['error'];

    if (error is Map) {
      final nestedError = _toStringKeyedMap(error);
      final nestedCode = nestedError?['code'];

      if (nestedCode != null && nestedCode.toString().trim().isNotEmpty) {
        return nestedCode.toString().trim().toUpperCase();
      }
    }

    if (error != null && error.toString().trim().isNotEmpty) {
      return error.toString().trim().toUpperCase();
    }

    return null;
  }

  /// Transforme un statut HTTP en exception applicative.
  ///
  /// Les erreurs autres que les validations explicitement identifiées
  /// restent des erreurs serveur. Elles ne doivent jamais être
  /// interprétées comme une preuve d'échec du paiement.
  AppException _exceptionFromStatus(
    int status, {
    String? code,
    Object? cause,
  }) {
    final errorCode = code ?? 'HTTP_$status';

    switch (status) {
      case 401:
        return AuthenticationException(
          'Authentification nécessaire pour effectuer cette opération.',
          code: errorCode,
          cause: cause,
        );

      case 403:
        return AuthorizationException(
          'Cette opération n’est pas autorisée.',
          code: errorCode,
          cause: cause,
        );

      case 400:
      case 422:
        return ValidationException(
          'Les informations transmises ne sont pas valides.',
          code: errorCode,
          cause: cause,
        );

      default:
        return ServerException(
          'Le serveur n’a pas pu traiter la demande.',
          code: errorCode,
          cause: cause,
        );
    }
  }

  /// Exécute une Edge Function et contrôle sa réponse.
  Future<Map<String, dynamic>> _invoke(
    String functionName, {
    required Map<String, dynamic> body,
  }) async {
    try {
      final response = await client.functions.invoke(
        functionName,
        body: body,
      );

      final status = response.status;
      final payload = _toStringKeyedMap(response.data);

      // 1. Traitement des réponses HTTP non réussies.
      if (status < 200 || status >= 300) {
        final code = _extractErrorCode(response.data);

        throw _exceptionFromStatus(
          status,
          code: code,
        );
      }

      // 2. Une réponse réussie doit contenir un objet JSON valide.
      if (payload == null) {
        throw const ServerException(
          'Le serveur a retourné une réponse invalide.',
          code: 'INVALID_RESPONSE',
        );
      }

      return payload;
    } on AppException {
      // Une exception applicative déjà identifiée ne doit pas être
      // transformée en une autre exception.
      rethrow;
    } on FunctionException catch (error) {
      // Supabase peut transmettre les erreurs HTTP sous forme
      // de FunctionException.
      final code = _extractErrorCode(error.details);

      throw _exceptionFromStatus(
        error.status,
        code: code,
        cause: error,
      );
    } on TimeoutException catch (error) {
      // Un délai dépassé ne permet pas de savoir si le prestataire
      // a déjà reçu ou traité la demande de paiement.
      throw NetworkException(
        'Le délai de communication avec le serveur est dépassé.',
        code: 'NETWORK_TIMEOUT',
        cause: error,
      );
    } catch (error) {
      // Toute erreur inattendue est conservée comme erreur technique.
      // Le contrôleur la considérera comme un résultat incertain.
      throw ServerException(
        'Une erreur inattendue est survenue pendant la communication '
        'avec le serveur.',
        code: 'REMOTE_CALL_FAILED',
        cause: error,
      );
    }
  }

  /// Récupère les informations publiques d'une facture Escrow.
  ///
  /// Cette méthode utilise l'Edge Function get-public-escrow.
  ///
  /// Elle ne nécessite pas de compte SebGo pour l'acheteur.
  /// La protection de l'accès repose sur le jeton de paiement
  /// et les contrôles effectués côté serveur.
  Future<Map<String, dynamic>> getPublicEscrow(
    String paymentToken,
  ) async {
    final normalizedToken = paymentToken.trim();

    if (normalizedToken.isEmpty) {
      throw const ValidationException(
        'Le jeton de paiement est obligatoire.',
        code: 'INVALID_PAYMENT_TOKEN',
      );
    }

    final payload = await _invoke(
      'get-public-escrow',
      body: {
        'token': normalizedToken,
      },
    );

    final rawEscrow = _toStringKeyedMap(payload['escrow']);

    if (rawEscrow == null) {
      throw const BusinessException(
        'Impossible de récupérer cette facture.',
        code: 'INVALID_ESCROW_RESPONSE',
      );
    }

    return rawEscrow;
  }

  /// Demande l'initialisation d'un paiement Escrow.
  ///
  /// IMPORTANT :
  /// - PENDING signifie que la demande a été acceptée ou enregistrée.
  /// - PENDING ne signifie PAS que le paiement est confirmé.
  /// - SUCCESS doit provenir d'une confirmation fiable du backend.
  /// - Une erreur technique ne doit pas déclencher automatiquement
  ///   une nouvelle tentative de paiement.
  ///
  /// L'acheteur n'a pas besoin d'un compte SebGo pour utiliser
  /// cette fonction publique.
  Future<Map<String, dynamic>> initiatePayment({
    required String paymentToken,
    required String buyerPhone,
    required String countryCode,
    required String paymentMethod,
  }) async {
    final normalizedToken = paymentToken.trim();
    final normalizedPhone = buyerPhone.trim();
    final normalizedCountry = countryCode.trim().toUpperCase();
    final normalizedMethod = paymentMethod.trim().toUpperCase();

    // Validation minimale des paramètres avant communication serveur.
    if (normalizedToken.isEmpty) {
      throw const ValidationException(
        'Le jeton de paiement est obligatoire.',
        code: 'INVALID_PAYMENT_TOKEN',
      );
    }

    if (normalizedPhone.isEmpty) {
      throw const ValidationException(
        'Le numéro de téléphone est obligatoire.',
        code: 'INVALID_BUYER_PHONE',
      );
    }

    if (!RegExp(r'^[A-Z]{2}$').hasMatch(normalizedCountry)) {
      throw const ValidationException(
        'Le code pays est invalide.',
        code: 'UNSUPPORTED_COUNTRY',
      );
    }

    if (normalizedMethod.isEmpty) {
      throw const ValidationException(
        'La méthode de paiement est obligatoire.',
        code: 'PAYMENT_METHOD_REQUIRED',
      );
    }

    return _invoke(
      'initiate-escrow-payment',
      body: {
        'token': normalizedToken,
        'buyer_phone': normalizedPhone,
        'country_code': normalizedCountry,
        'payment_method': normalizedMethod,
      },
    );
  }
}
