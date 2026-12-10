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

  /// Saves the role on the signed-in profile. A phone is only passed for
  /// landlords, as unverified contact info.
  Future<AuthSession> selectRole({
    required AuthSession session,
    required UserRole role,
    String? phone,
  });

  Future<void> signOut();
}