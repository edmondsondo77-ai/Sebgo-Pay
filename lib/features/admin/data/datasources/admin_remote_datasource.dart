import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/admin/data/models/merchant_application_model.dart';

class AdminRemoteDataSource {
  final SupabaseClient _client;

  AdminRemoteDataSource(this._client);

  Future<T> _execute<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on AuthException catch (error) {
      throw AuthenticationException(error.message, cause: error);
    } on PostgrestException catch (error) {
      throw ServerException(
        error.message,
        code: error.code,
        cause: error,
      );
    } on FormatException catch (error) {
      throw ServerException(
        error.message,
        code: 'INVALID_ADMIN_RESPONSE',
        cause: error,
      );
    }
  }

  Future<bool> isCurrentUserAdmin() {
    return _execute(() async {
      final result = await _client.rpc('is_current_user_admin');

      if (result is bool) return result;

      throw const ServerException(
        'Réponse invalide du contrôle d’accès administrateur.',
        code: 'INVALID_ADMIN_ACCESS_RESPONSE',
      );
    });
  }

  Future<List<MerchantApplicationModel>> listMerchantApplications({
    String? status,
    int limit = 50,
    int offset = 0,
  }) {
    return _execute(() async {
      final result = await _client.rpc(
        'list_merchant_onboarding_requests',
        params: {
          'p_status': status,
          'p_limit': limit,
          'p_offset': offset,
        },
      );

      if (result is! List) {
        throw const ServerException(
          'Réponse invalide lors du chargement des demandes marchandes.',
          code: 'INVALID_ADMIN_LIST_RESPONSE',
        );
      }

      return result.map((row) {
        if (row is! Map) {
          throw const FormatException(
            'Une demande marchande possède un format invalide.',
          );
        }

        return MerchantApplicationModel.fromMap(
          Map<String, dynamic>.from(row),
        );
      }).toList(growable: false);
    });
  }

  Future<void> reviewMerchantApplication({
    required String requestId,
    required String decision,
    String? rejectionReason,
  }) {
    return _execute(() async {
      await _client.rpc(
        'review_merchant_onboarding_request',
        params: {
          'p_request_id': requestId,
          'p_decision': decision,
          'p_rejection_reason': rejectionReason,
        },
      );
    });
  }
}
