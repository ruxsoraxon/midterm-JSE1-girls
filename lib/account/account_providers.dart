import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';

/// The signed-in person's profile. Invalidate it after saving.
final accountProfileProvider = FutureProvider.autoDispose<AccountProfile>((
  ref,
) async {
  final session = ref.watch(authSessionProvider);
  if (session == null) {
    throw const AuthFailure(AuthFailureReason.unknown);
  }
  return ref.watch(authServiceProvider).loadProfile(session: session);
});
