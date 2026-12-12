import 'package:shared_preferences/shared_preferences.dart';

import 'session_store.dart';

class SharedPreferencesSessionStore implements SessionStore {
  SharedPreferencesSessionStore(this._preferences);

  static const _key = 'auth_refresh_token';

  final SharedPreferences _preferences;

  @override
  Future<String?> readRefreshToken() async => _preferences.getString(_key);

  @override
  Future<void> saveRefreshToken(String refreshToken) async {
    await _preferences.setString(_key, refreshToken);
  }

  @override
  Future<void> clear() async {
    await _preferences.remove(_key);
  }
}
