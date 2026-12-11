import 'auth_models.dart';

abstract class AuthService {
  /// Returns a session, or null when the email must be confirmed first.
  Future<AuthSession?> signUp({
    required String email,
    required String password,
  });

  Future<AuthSession> signIn({required String email, required String password});

  /// Saves the chosen role as `requestedRole` on the signed-in profile. It
  /// never changes the authorization `role`. A phone is only passed for
  /// landlords, as unverified contact info.
  Future<AuthSession> selectRole({
    required AuthSession session,
    required UserRole role,
    String? phone,
  });

  Future<void> signOut({required AuthSession session});
}
