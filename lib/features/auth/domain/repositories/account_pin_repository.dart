/// Contrat dédié à la gestion du PIN du compte.
///
/// Le PIN est commun aux espaces client et marchand.
/// Sa vérification ne dépend donc pas du rôle de l'utilisateur.
abstract class AccountPinRepository {
  Future<bool> verifyAccountPin({required String pin});

  Future<bool> hasAccountPinConfigured();
}
