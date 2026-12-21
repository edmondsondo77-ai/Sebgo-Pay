// Contrat de gestion du cycle de vie des installations push.
abstract interface class PushInstallationLifecycle {
  // Dissocie toutes les installations du compte actuellement authentifié.
  Future<void> unregisterAll();
}
