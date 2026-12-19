import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/supabase_listing_repository.dart' show supabaseConfigProvider;
import 'auth_models.dart';
import 'auth_service.dart';
import 'fake_auth_service.dart';
import 'session_store.dart';
import 'supabase_auth_service.dart';

/// Sample mode uses the in-memory fake; Supabase mode uses the real service.
/// Tests override this provider with their own [FakeAuthService].
final authServiceProvider = Provider<AuthService>((ref) {
  final config = ref.watch(supabaseConfigProvider);
  if (config == null) {
    return FakeAuthService();
  }
  return SupabaseAuthService(config: config);
});

/// Where the refresh token is kept between launches. main() replaces this with
/// a store backed by shared_preferences.
final sessionStoreProvider = Provider<SessionStore>(
  (ref) => InMemorySessionStore(),
);

class AuthSessionNotifier extends Notifier<AuthSession?> {
  @override
  AuthSession? build() => null;

  AuthService get _service => ref.read(authServiceProvider);
  SessionStore get _store => ref.read(sessionStoreProvider);

  Future<void> _remember(AuthSession session) async {
    final token = session.refreshToken;
    if (token != null) {
      await _store.saveRefreshToken(token);
    }
  }

  /// Signs the person back in from the saved token. Called once at startup.
  /// It never throws: if the server is unreachable the person simply starts
  /// signed out and the saved token is kept for next time.
  Future<void> restore() async {
    final token = await _store.readRefreshToken();
    if (token == null) {
      return;
    }
    try {
      final session = await _service
          .restoreSession(token)
          .timeout(const Duration(seconds: 5));
      if (session == null) {
        await _store.clear();
        return;
      }
      state = session;
      await _remember(session);
    } on AuthFailure {
      // Offline or server error: stay signed out, keep the token.
    } on TimeoutException {
      // Same as above.
    }
  }

  /// Returns the new session, or null when the email must be confirmed.
  Future<AuthSession?> signUp({
    required String email,
    required String password,
  }) async {
    final session = await _service.signUp(email: email, password: password);
    state = session;
    if (session != null) {
      await _remember(session);
    }
    return session;
  }

  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final session = await _service.signIn(email: email, password: password);
    state = session;
    await _remember(session);
    return session;
  }

  Future<AuthSession> selectRole({
    required UserRole role,
    String? phone,
  }) async {
    final current = state;
    if (current == null) {
      throw const AuthFailure(AuthFailureReason.unknown);
    }
    final updated = await _service.selectRole(
      session: current,
      role: role,
      phone: phone,
    );
    state = updated;
    return updated;
  }

  Future<AccountProfile> updateProfile({
    required String displayName,
    String? phone,
  }) async {
    final current = state;
    if (current == null) {
      throw const AuthFailure(AuthFailureReason.unknown);
    }
    return _service.updateProfile(
      session: current,
      displayName: displayName,
      phone: phone,
    );
  }

  Future<void> signOut() async {
    final current = state;
    state = null;
    await _store.clear();
    if (current != null) {
      await _service.signOut(session: current);
    }
  }
}

/// The signed-in session, or null when signed out.
final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession?>(
  AuthSessionNotifier.new,
);

/// The signed-in person's role, or null when signed out.
final accountRoleProvider = Provider<UserRole?>(
  (ref) => ref.watch(authSessionProvider)?.role,
);
