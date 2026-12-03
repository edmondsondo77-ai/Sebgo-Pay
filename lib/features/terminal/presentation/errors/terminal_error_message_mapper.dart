import 'package:sebgo_pay/core/errors/app_exception.dart';

/// Convertit les erreurs techniques du terminal en messages utilisateur.
class TerminalErrorMessageMapper {
  const TerminalErrorMessageMapper();

  String map(Object error) {
    if (error is NetworkException) {
      return 'Vérifiez votre connexion Internet et réessayez.';
    }

    if (error is AuthenticationException) {
      return 'Votre session a expiré. Veuillez vous reconnecter.';
    }

    if (error is AuthorizationException) {
      return "Vous n'êtes pas autorisé à effectuer cette opération.";
    }

    if (error is ValidationException) {
      return 'Les informations saisies sont invalides.';
    }

    if (error is BusinessException) {
      return 'Cette opération ne peut pas être effectuée pour le moment.';
    }

    if (error is ServerException) {
      return 'Le service est momentanément indisponible. '
          'Réessayez plus tard.';
    }

    if (error is StorageException) {
      return 'Impossible d’accéder aux données enregistrées localement. '
          'Veuillez réessayer.';
    }

    if (error is FormatException) {
      return 'La réponse reçue du serveur est incorrecte.';
    }

    return 'Une erreur inattendue est survenue. Veuillez réessayer.';
  }
}
