import 'auth_models.dart';

abstract class AuthService {
  /// Returns a session, or null when the email must be confirmed first.
  Future<AuthSession?> signUp({
    required String email,
    required String password,
  });

  Future<AuthSession> signIn({
    required String email,
    required String password,
  });

  /// Exchanges a saved refresh token for a fresh session. Returns null when
  /// the token is no longer valid; throws [AuthFailure] when the server cannot
  /// be reached.
  Future<AuthSession?> restoreSession(String refreshToken);

  /// Asks the backend to email a password reset link. The outcome is the same
  /// whether or not the address has an account.
  Future<void> requestPasswordReset(String email);

  /// Sends the confirmation email again.
  Future<void> resendConfirmation(String email);

  /// Saves the chosen role on the signed-in profile and marks the role step as
  /// done. A phone is required for landlords and is stored as unverified
  /// contact info.
  Future<AuthSession> selectRole({
    required AuthSession session,
    required UserRole role,
    String? phone,
  });

  Future<AccountProfile> loadProfile({required AuthSession session});

  /// Saves the display name and phone. A null phone clears it.
  Future<AccountProfile> updateProfile({
    required AuthSession session,
    required String displayName,
    String? phone,
  });

  Future<void> signOut({required AuthSession session});
}