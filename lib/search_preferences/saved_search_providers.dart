import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import '../data/supabase_listing_repository.dart' show supabaseConfigProvider;
import 'saved_search.dart';
import 'saved_search_repository.dart';

/// Where sample mode keeps saved searches. main() replaces this with a store
/// backed by shared_preferences; the default is in memory.
final savedSearchStoreProvider = Provider<SavedSearchStore>(
  (ref) => InMemorySavedSearchStore(),
);

/// The repository for the signed-in account, or null when signed out. Supabase
/// mode uses the account's access token, so row-level security applies.
final savedSearchRepositoryProvider = Provider<SavedSearchRepository?>((ref) {
  final session = ref.watch(authSessionProvider);
  if (session == null) return null;
  final config = ref.watch(supabaseConfigProvider);
  if (config != null) {
    final repository = SupabaseSavedSearchRepository(
      config: config,
      accessToken: session.accessToken,
    );
    ref.onDispose(repository.close);
    return repository;
  }
  return LocalSavedSearchRepository(
    ref.watch(savedSearchStoreProvider),
    session.userId,
  );
});

/// The signed-in student's saved searches, newest first. Signing out or
/// switching account rebuilds it, so one account never sees another's.
class SavedSearchesNotifier extends AsyncNotifier<List<SavedSearch>> {
  @override
  Future<List<SavedSearch>> build() async {
    final repository = ref.watch(savedSearchRepositoryProvider);
    if (repository == null) return const [];
    return repository.list();
  }

  SavedSearchRepository get _repository {
    final repository = ref.read(savedSearchRepositoryProvider);
    if (repository == null) {
      throw const SavedSearchException(SavedSearchFailure.signInRequired);
    }
    return repository;
  }

  Future<void> add(SavedSearchInput input) async {
    final created = await _repository.create(input);
    state = AsyncData([created, ...?state.value]);
  }

  Future<void> edit(String id, SavedSearchInput input) async {
    final updated = await _repository.update(id, input);
    state = AsyncData([
      for (final search in state.value ?? const <SavedSearch>[])
        if (search.id == id) updated else search,
    ]);
  }

  Future<void> remove(String id) async {
    await _repository.delete(id);
    state = AsyncData([
      for (final search in state.value ?? const <SavedSearch>[])
        if (search.id != id) search,
    ]);
  }
}

/// No automatic retry: a failed load shows an error with a Retry button.
final savedSearchesProvider =
    AsyncNotifierProvider<SavedSearchesNotifier, List<SavedSearch>>(
      SavedSearchesNotifier.new,
      retry: (retryCount, error) => null,
    );
