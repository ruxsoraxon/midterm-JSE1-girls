import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../data/contact_repository.dart';
import 'viewing_request.dart';

final viewingRequestsProvider = FutureProvider<List<ViewingRequest>>((
  ref,
) async {
  final session = ref.watch(authSessionProvider);
  if (session == null) return const [];
  return ref
      .watch(contactRepositoryProvider)
      .getViewingRequests(session: session);
});
