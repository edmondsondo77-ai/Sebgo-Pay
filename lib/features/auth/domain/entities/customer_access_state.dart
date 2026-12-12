/// Résultat du contrôle d'accès à l'espace client.
enum CustomerAccessState {
  authenticated,
  merchantAuthenticated,
  unauthenticated,
  profileMissing,
  unauthorizedRole,
  inactive,
  pinSetupRequired,
  error,
}
