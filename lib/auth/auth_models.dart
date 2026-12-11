enum UserRole {
  student,
  landlord;

  static UserRole fromName(String? name) => UserRole.values.firstWhere(
    (role) => role.name == name,
    orElse: () => UserRole.student,
  );
}

enum AccountEntry { student, landlordPending, landlord }

class AuthSession {
  const AuthSession({
    required this.userId,
    required this.email,
    required this.role,
    required this.requestedRole,
    required this.accessToken,
  });

  final String userId;
  final String email;

  /// What the account is allowed to do. Only a trusted operator sets this
  /// to landlord.
  final UserRole role;

  /// What the person chose on the role screen.
  final UserRole requestedRole;

  final String accessToken;

  AccountEntry get entry {
    if (role == UserRole.landlord) {
      return AccountEntry.landlord;
    }
    if (requestedRole == UserRole.landlord) {
      return AccountEntry.landlordPending;
    }
    return AccountEntry.student;
  }

  AuthSession copyWith({UserRole? role, UserRole? requestedRole}) =>
      AuthSession(
        userId: userId,
        email: email,
        role: role ?? this.role,
        requestedRole: requestedRole ?? this.requestedRole,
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
