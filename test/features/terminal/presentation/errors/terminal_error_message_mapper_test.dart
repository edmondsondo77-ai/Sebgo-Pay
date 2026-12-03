import 'package:flutter_test/flutter_test.dart';
import 'package:sebgo_pay/core/errors/app_exception.dart';
import 'package:sebgo_pay/features/terminal/presentation/errors/terminal_error_message_mapper.dart';

void main() {
  const mapper = TerminalErrorMessageMapper();

  group('TerminalErrorMessageMapper', () {
    test('traduit NetworkException', () {
      expect(
        mapper.map(const NetworkException('Erreur réseau')),
        'Vérifiez votre connexion Internet et réessayez.',
      );
    });

    test('traduit AuthenticationException', () {
      expect(
        mapper.map(const AuthenticationException('Session expirée')),
        'Votre session a expiré. Veuillez vous reconnecter.',
      );
    });

    test('traduit AuthorizationException', () {
      expect(
        mapper.map(const AuthorizationException('Accès refusé')),
        "Vous n'êtes pas autorisé à effectuer cette opération.",
      );
    });

    test('traduit ValidationException', () {
      expect(
        mapper.map(const ValidationException('Donnée invalide')),
        'Les informations saisies sont invalides.',
      );
    });

    test('traduit BusinessException', () {
      expect(
        mapper.map(const BusinessException('Opération impossible')),
        'Cette opération ne peut pas être effectuée pour le moment.',
      );
    });

    test('traduit ServerException', () {
      expect(
        mapper.map(const ServerException('Erreur serveur')),
        'Le service est momentanément indisponible. '
        'Réessayez plus tard.',
      );
    });

    test('traduit StorageException', () {
      expect(
        mapper.map(const StorageException('Erreur stockage')),
        'Impossible d’accéder aux données enregistrées localement. '
        'Veuillez réessayer.',
      );
    });

    test('traduit FormatException native', () {
      expect(
        mapper.map(const FormatException('Format incorrect')),
        'La réponse reçue du serveur est incorrecte.',
      );
    });

    test('utilise un message générique pour une erreur inconnue', () {
      expect(
        mapper.map(Exception('Détail technique confidentiel')),
        'Une erreur inattendue est survenue. Veuillez réessayer.',
      );
    });
  });
}
