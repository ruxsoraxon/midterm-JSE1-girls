enum UserRole {
  student,
  landlord;

  static UserRole fromName(String? name) => UserRole.values.firstWhere(
    (role) => role.name == name,
    orElse: () => UserRole.student,
  );
}

class AuthSession {
  const AuthSession({
    required this.userId,
    required this.email,
    required this.role,
    required this.roleSelected,
    required this.accessToken,
    this.refreshToken,
  });

  final String userId;
  final String email;
  final UserRole role;

  /// False until the person has finished the role screen. Someone who
  /// confirms their email later signs in with this still false.
  final bool roleSelected;

  final String accessToken;

  /// Used to restore the session after the app restarts.
  final String? refreshToken;

  AuthSession copyWith({UserRole? role, bool? roleSelected}) => AuthSession(
    userId: userId,
    email: email,
    role: role ?? this.role,
    roleSelected: roleSelected ?? this.roleSelected,
    accessToken: accessToken,
    refreshToken: refreshToken,
  );
}

enum AuthFailureReason {
  invalidCredentials,
  emailAlreadyRegistered,
  emailNotConfirmed,
  weakPassword,
  network,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.reason);

  final AuthFailureReason reason;
}
