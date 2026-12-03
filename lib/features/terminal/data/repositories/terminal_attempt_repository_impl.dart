import 'dart:convert';

import 'package:sebgo_pay/core/errors/app_exception.dart';

import '../../domain/entities/terminal_transaction_attempt.dart';
import '../../domain/repositories/terminal_attempt_repository.dart';
import '../datasources/terminal_attempt_local_datasource.dart';
import '../models/terminal_transaction_attempt_model.dart';

/// Implémentation du repository de persistance des tentatives Terminal.
///
/// Le Domain dépend uniquement du contrat TerminalAttemptRepository.
/// Cette classe assure la conversion JSON et l'accès au stockage sécurisé.
class TerminalAttemptRepositoryImpl implements TerminalAttemptRepository {
  final TerminalAttemptLocalDataSource _localDataSource;

  TerminalAttemptRepositoryImpl(this._localDataSource);

  @override
  Future<TerminalTransactionAttempt?> getAttempt(
    String merchantId,
  ) async {
    _validateMerchantId(merchantId);

    try {
      final rawData = await _localDataSource.readAttempt(merchantId);

      if (rawData == null) {
        return null;
      }

      final decoded = jsonDecode(rawData);

      if (decoded is! Map) {
        throw const FormatException(
          'Le contenu du stockage doit être un objet JSON.',
        );
      }

      final model = TerminalTransactionAttemptModel.fromJson(
        Map<String, dynamic>.from(decoded),
      );

      if (model.attempt.merchantId != merchantId) {
        throw const FormatException(
          'La tentative ne correspond pas au marchand demandé.',
        );
      }

      return model.toEntity();
    } on FormatException catch (error) {
      throw StorageException(
        'Les données de la tentative sont corrompues. '
        'Aucune nouvelle transaction ne doit être lancée.',
        code: 'TERMINAL_ATTEMPT_CORRUPTED',
        cause: error,
      );
    } catch (error) {
      throw StorageException(
        'Impossible de lire la tentative enregistrée.',
        code: 'TERMINAL_ATTEMPT_READ_FAILED',
        cause: error,
      );
    }
  }

  @override
  Future<void> saveAttempt(TerminalTransactionAttempt attempt) async {
    _validateMerchantId(attempt.merchantId);

    try {
      final json = TerminalTransactionAttemptModel.fromEntity(attempt).toJson();

      final encoded = jsonEncode(json);

      await _localDataSource.writeAttempt(
        merchantId: attempt.merchantId,
        value: encoded,
      );
    } catch (error) {
      throw StorageException(
        'Impossible de sauvegarder la tentative de transaction.',
        code: 'TERMINAL_ATTEMPT_SAVE_FAILED',
        cause: error,
      );
    }
  }

  @override
  Future<void> clearAttempt(String merchantId) async {
    _validateMerchantId(merchantId);

    try {
      await _localDataSource.deleteAttempt(merchantId);
    } catch (error) {
      throw StorageException(
        'Impossible de supprimer la tentative enregistrée.',
        code: 'TERMINAL_ATTEMPT_DELETE_FAILED',
        cause: error,
      );
    }
  }

  void _validateMerchantId(String merchantId) {
    if (merchantId.trim().isEmpty) {
      throw const ValidationException(
        'Un identifiant marchand est obligatoire.',
        code: 'INVALID_MERCHANT_ID',
      );
    }
  }
}
