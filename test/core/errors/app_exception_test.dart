import 'package:flutter_test/flutter_test.dart';

import 'package:sebgo_pay/core/errors/app_exception.dart';

void main() {
  group('AppException', () {
    test('retourne uniquement le message lorsque le code est absent', () {
      const exception = ServerException('Erreur serveur.');

      expect(exception.toString(), 'Erreur serveur.');
    });

    test('préfixe le message lorsque le code est présent', () {
      const exception = ServerException(
        'Erreur serveur.',
        code: 'SERVER_ERROR',
      );

      expect(exception.toString(), 'SERVER_ERROR: Erreur serveur.');
    });
  });
}
