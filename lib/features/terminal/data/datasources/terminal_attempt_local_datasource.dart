import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Source de données locale sécurisée des tentatives Terminal.
///
/// Cette classe ne connaît ni les entités Domain ni les repositories.
/// Elle assure uniquement la lecture, l'écriture et la suppression
/// des données brutes dans le stockage sécurisé.
class TerminalAttemptLocalDataSource {
  static const String _keyPrefix = 'sebgo_terminal_attempt_v1_';

  final FlutterSecureStorage _storage;

  TerminalAttemptLocalDataSource({
    required FlutterSecureStorage storage,
  }) : _storage = storage;

  Future<String?> readAttempt(String merchantId) {
    _validateMerchantId(merchantId);

    return _storage.read(
      key: _storageKey(merchantId),
    );
  }

  Future<void> writeAttempt({
    required String merchantId,
    required String value,
  }) async {
    _validateMerchantId(merchantId);

    if (value.isEmpty) {
      throw ArgumentError.value(
        value,
        'value',
        'Les données de tentative ne peuvent pas être vides.',
      );
    }

    await _storage.write(
      key: _storageKey(merchantId),
      value: value,
    );
  }

  Future<void> deleteAttempt(String merchantId) async {
    _validateMerchantId(merchantId);

    await _storage.delete(
      key: _storageKey(merchantId),
    );
  }

  String _storageKey(String merchantId) {
    return '$_keyPrefix${merchantId.trim()}';
  }

  void _validateMerchantId(String merchantId) {
    if (merchantId.trim().isEmpty) {
      throw ArgumentError.value(
        merchantId,
        'merchantId',
        'Un identifiant marchand est obligatoire.',
      );
    }
  }
}
