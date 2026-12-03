/// Classe de base des erreurs applicatives de SebGo Pay.
///
/// Les couches Data et Domain peuvent utiliser ces exceptions
/// pour transmettre des erreurs identifiables sans dÃ©pendre
/// de l'interface utilisateur.
abstract class AppException implements Exception {
  final String message;
  final String? code;
  final Object? cause;

  const AppException(
    this.message, {
    this.code,
    this.cause,
  });

  @override
  String toString() {
    if (code == null) {
      return message;
    }

    return '$code: $message';
  }
}

/// Erreur liÃ©e Ã  la connexion ou Ã  la communication rÃ©seau.
class NetworkException extends AppException {
  const NetworkException(
    super.message, {
    super.code,
    super.cause,
  });
}

/// Erreur provenant d'un service distant ou du backend.
class ServerException extends AppException {
  const ServerException(
    super.message, {
    super.code,
    super.cause,
  });
}

/// Session absente, expirÃ©e ou invalide.
class AuthenticationException extends AppException {
  const AuthenticationException(
    super.message, {
    super.code,
    super.cause,
  });
}

/// Utilisateur connectÃ© mais non autorisÃ© Ã  effectuer l'action.
class AuthorizationException extends AppException {
  const AuthorizationException(
    super.message, {
    super.code,
    super.cause,
  });
}

/// DonnÃ©es ou paramÃ¨tres invalides.
class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    super.code,
    super.cause,
  });
}

/// Erreur mÃ©tier : opÃ©ration impossible selon les rÃ¨gles applicatives.
class BusinessException extends AppException {
  const BusinessException(
    super.message, {
    super.code,
    super.cause,
  });
}

// Erreur liée à la lecture ou à l'écriture du stockage local sécurisé.
class StorageException extends AppException {
  const StorageException(
    super.message, {
    super.code,
    super.cause,
  });
}
