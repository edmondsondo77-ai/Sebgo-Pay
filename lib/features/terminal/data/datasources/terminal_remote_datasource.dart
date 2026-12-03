import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sebgo_pay/core/errors/app_exception.dart';

class TerminalRemoteDataSource {
  final SupabaseClient _client;

  TerminalRemoteDataSource(this._client);

  Future<Map<String, dynamic>> executeTerminalAction({
    required Map<String, dynamic> payload,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null || user.id.isEmpty) {
      throw const AuthenticationException(
        'Session non authentifiee. Veuillez vous reconnecter.',
        code: 'SESSION_REQUIRED',
      );
    }

    try {
      final requestPayload = {
        ...payload,
        'p_merchant_id': user.id,
      };

      final response = await _client.functions.invoke(
        'terminal-transaction',
        body: requestPayload,
      );

      if (response.data is! Map) {
        throw const ServerException(
          'La reponse du serveur est invalide.',
          code: 'INVALID_SERVER_RESPONSE',
        );
      }

      final data = Map<String, dynamic>.from(response.data as Map);

      if (data['success'] != true) {
        throw const ServerException(
          "Impossible d'enregistrer la transaction.",
          code: 'TERMINAL_TRANSACTION_FAILED',
        );
      }

      return data;
    } on AppException {
      rethrow;
    } on FunctionException catch (error) {
      final status = error.status;

      if (status == 401) {
        throw AuthenticationException(
          'Votre session a expire. Veuillez vous reconnecter.',
          code: 'AUTHENTICATION_FAILED',
          cause: error,
        );
      }

      if (status == 403) {
        throw AuthorizationException(
          "Vous n'etes pas autorise a effectuer cette operation.",
          code: 'TERMINAL_FORBIDDEN',
          cause: error,
        );
      }

      if (status == 400 || status == 422) {
        throw ValidationException(
          'Les informations de la transaction sont invalides.',
          code: 'TERMINAL_VALIDATION_FAILED',
          cause: error,
        );
      }

      throw ServerException(
        'Echec de la communication avec le service Terminal.',
        code: 'TERMINAL_FUNCTION_ERROR',
        cause: error,
      );
    } on AuthException catch (error) {
      throw AuthenticationException(
        'Votre session a expire. Veuillez vous reconnecter.',
        code: 'AUTHENTICATION_FAILED',
        cause: error,
      );
    } on PostgrestException catch (error) {
      throw ServerException(
        'Une erreur est survenue lors du traitement de votre demande.',
        code: error.code,
        cause: error,
      );
    } on TimeoutException catch (error) {
      throw NetworkException(
        'Le resultat de la transaction est incertain. Verifiez son statut avant toute nouvelle tentative.',
        code: 'TRANSACTION_RESULT_UNKNOWN',
        cause: error,
      );
    }
  }
}
