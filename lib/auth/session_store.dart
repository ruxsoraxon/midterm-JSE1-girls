/// Keeps the refresh token between app launches.
abstract class SessionStore {
  Future<String?> readRefreshToken();

  Future<void> saveRefreshToken(String refreshToken);

  Future<void> clear();
}

/// Default store, and the one tests use. Nothing survives a restart.
class InMemorySessionStore implements SessionStore {
  String? _refreshToken;

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<void> saveRefreshToken(String refreshToken) async {
    _refreshToken = refreshToken;
  }

  @override
  Future<void> clear() async {
    _refreshToken = null;
  }
}
