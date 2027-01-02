import 'auth_models.dart';
import 'auth_service.dart';

class _FakeAccount {
  _FakeAccount({
    required this.id,
    required this.email,
    required this.password,
    required this.confirmed,
  }) : displayName = email.split('@').first;

  final String id;
  final String email;
  final String password;
  bool confirmed;
  UserRole role = UserRole.student;
  bool roleSelected = false;
  String displayName;
  String? phone;
}

/// In-memory [AuthService] for widget tests and sample mode.
class FakeAuthService implements AuthService {
  FakeAuthService({this.requireEmailConfirmation = false});

  final bool requireEmailConfirmation;

  /// While set, every method that talks to the backend throws this failure.
  AuthFailureReason? failWith;

  /// Test helpers: the emails the "backend" was asked to send to.
  final List<String> passwordResetRequests = [];
  final List<String> confirmationResends = [];

  final Map<String, _FakeAccount> _accounts = {};

  /// Test helper: what opening the confirmation link in the email does.
  void confirmEmail(String email) {
    _accounts[_key(email)]!.confirmed = true;
  }

  /// Test helper: the phone stored on the profile.
  String? phoneFor(String email) => _accounts[_key(email)]?.phone;

  /// Test helper: the display name stored on the profile.
  String? displayNameFor(String email) => _accounts[_key(email)]?.displayName;

  String _key(String email) => email.trim().toLowerCase();

  String _refreshTokenFor(_FakeAccount account) => 'fake-refresh-${account.id}';

  void _throwIfFailing() {
    final reason = failWith;
    if (reason != null) {
      throw AuthFailure(reason);
    }
  }

  _FakeAccount _accountFor(AuthSession session) {
    final account = _accounts[_key(session.email)];
    if (account == null) {
      throw const AuthFailure(AuthFailureReason.unknown);
    }
    return account;
  }

  AuthSession _sessionFor(_FakeAccount account) => AuthSession(
    userId: account.id,
    email: account.email,
    role: account.role,
    roleSelected: account.roleSelected,
    accessToken: 'fake-token-${account.id}',
    refreshToken: _refreshTokenFor(account),
  );

  AccountProfile _profileFor(_FakeAccount account) => AccountProfile(
    displayName: account.displayName,
    role: account.role,
    phone: account.phone,
  );

  @override
  Future<AuthSession?> signUp({
    required String email,
    required String password,
  }) async {
    _throwIfFailing();
    final key = _key(email);
    if (_accounts.containsKey(key)) {
      throw const AuthFailure(AuthFailureReason.emailAlreadyRegistered);
    }
    final account = _FakeAccount(
      // From the email, not a counter: a counter starts again with every app
      // run, so a new person would get the ID (and saved data) of someone else.
      id: 'user-$key',
      email: key,
      password: password,
      confirmed: !requireEmailConfirmation,
    );
    _accounts[key] = account;
    return account.confirmed ? _sessionFor(account) : null;
  }

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    _throwIfFailing();
    final account = _accounts[_key(email)];
    if (account == null || account.password != password) {
      throw const AuthFailure(AuthFailureReason.invalidCredentials);
    }
    if (!account.confirmed) {
      throw const AuthFailure(AuthFailureReason.emailNotConfirmed);
    }
    return _sessionFor(account);
  }

  @override
  Future<AuthSession?> restoreSession(String refreshToken) async {
    _throwIfFailing();
    for (final account in _accounts.values) {
      if (account.confirmed && _refreshTokenFor(account) == refreshToken) {
        return _sessionFor(account);
      }
    }
    return null;
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    _throwIfFailing();
    passwordResetRequests.add(_key(email));
  }

  @override
  Future<void> resendConfirmation(String email) async {
    _throwIfFailing();
    confirmationResends.add(_key(email));
  }

  @override
  Future<AuthSession> selectRole({
    required AuthSession session,
    required UserRole role,
    String? phone,
  }) async {
    _throwIfFailing();
    final account = _accountFor(session);
    account.role = role;
    account.roleSelected = true;
    final trimmedPhone = phone?.trim();
    if (trimmedPhone != null && trimmedPhone.isNotEmpty) {
      account.phone = trimmedPhone;
    }
    return _sessionFor(account);
  }

  @override
  Future<AccountProfile> loadProfile({required AuthSession session}) async {
    _throwIfFailing();
    return _profileFor(_accountFor(session));
  }

  @override
  Future<AccountProfile> updateProfile({
    required AuthSession session,
    required String displayName,
    String? phone,
  }) async {
    _throwIfFailing();
    final account = _accountFor(session);
    final trimmedPhone = phone?.trim();
    final newPhone = (trimmedPhone == null || trimmedPhone.isEmpty)
        ? null
        : trimmedPhone;
    // The database refuses a landlord without a phone.
    if (account.role == UserRole.landlord && newPhone == null) {
      throw const AuthFailure(AuthFailureReason.unknown);
    }
    account.displayName = displayName.trim();
    account.phone = newPhone;
    return _profileFor(account);
  }

  @override
  Future<void> signOut({required AuthSession session}) async {}
}
