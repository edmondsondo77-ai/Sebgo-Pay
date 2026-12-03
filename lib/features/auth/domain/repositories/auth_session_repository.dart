abstract class AuthSessionRepository {
  Future<void> sendOtp({
    required String phone,
    required bool shouldCreateUser,
  });

  Future<bool> verifyOtp({
    required String phone,
    required String token,
  });

  Future<bool> hasActiveSession();

  Future<String?> getCurrentUserRole();

  Future<bool> isCurrentUserActive();

  Future<void> signOut();
}
