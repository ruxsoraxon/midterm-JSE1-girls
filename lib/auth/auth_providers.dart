import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/supabase_listing_repository.dart' show supabaseConfigProvider;
import 'auth_models.dart';
import 'auth_service.dart';
import 'fake_auth_service.dart';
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

class AuthSessionNotifier extends Notifier<AuthSession?> {
  @override
  AuthSession? build() => null;

  AuthService get _service => ref.read(authServiceProvider);

  /// Returns the new session, or null when the email must be confirmed.
  Future<AuthSession?> signUp({
    required String email,
    required String password,
  }) async {
    final session = await _service.signUp(email: email, password: password);
    state = session;
    return session;
  }

  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final session = await _service.signIn(email: email, password: password);
    state = session;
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

  Future<void> signOut() async {
    final current = state;
    state = null;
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
