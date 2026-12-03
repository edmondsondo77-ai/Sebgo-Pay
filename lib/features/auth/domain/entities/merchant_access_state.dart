/// Représente le résultat de la vérification de l'accès marchand.
enum MerchantAccessState {
  authenticated,
  unauthenticated,
  profileMissing,
  onboardingIncomplete,
  unauthorizedRole,
  inactive,
  error,
}
