// Contrat de cycle de vie du suivi des installations push.
abstract interface class PushInstallationSessionLifecycle {
  void start({
    required Stream<String?> userIdChanges,
    String? initialUserId,
  });

  Future<void> dispose();
}
