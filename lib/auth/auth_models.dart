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
    required this.accessToken,
  });

  final String userId;
  final String email;
  final UserRole role;
  final String accessToken;

  AuthSession copyWith({UserRole? role}) => AuthSession(
    userId: userId,
    email: email,
    role: role ?? this.role,
    accessToken: accessToken,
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
