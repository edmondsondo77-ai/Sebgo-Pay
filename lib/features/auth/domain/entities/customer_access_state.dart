/// Résultat du contrôle d'accès à l'espace client.
enum CustomerAccessState {
  authenticated,
  unauthenticated,
  profileMissing,
  unauthorizedRole,
  inactive,
  pinSetupRequired,
  error,
}
