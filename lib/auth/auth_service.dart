import 'auth_models.dart';

abstract class AuthService {
  /// Returns a session, or null when the email must be confirmed first.
  Future<AuthSession?> signUp({
    required String email,
    required String password,
  });

  Future<AuthSession> signIn({required String email, required String password});

  /// Exchanges a saved refresh token for a fresh session. Returns null when
  /// the token is no longer valid; throws [AuthFailure] when the server cannot
  /// be reached.
  Future<AuthSession?> restoreSession(String refreshToken);

  /// Saves the chosen role on the signed-in profile and marks the role step as
  /// done. A phone is required for landlords and is stored as unverified
  /// contact info.
  Future<AuthSession> selectRole({
    required AuthSession session,
    required UserRole role,
    String? phone,
  });

  Future<void> signOut({required AuthSession session});
}
