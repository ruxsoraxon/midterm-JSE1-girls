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

  /// Shows a finished change. If the account changed while the request was
  /// running, the result belongs to the previous account, so the list of the
  /// current one is loaded again instead.
  void _show(
    SavedSearchRepository repository,
    List<SavedSearch> Function(List<SavedSearch> searches) change,
  ) {
    if (!ref.mounted) return;
    if (!identical(ref.read(savedSearchRepositoryProvider), repository)) {
      ref.invalidateSelf();
      return;
    }
    state = AsyncData(change(state.value ?? const []));
  }

  Future<void> add(SavedSearchInput input) async {
    final repository = _repository;
    final created = await repository.create(input);
    _show(repository, (searches) => [created, ...searches]);
  }

  Future<void> edit(String id, SavedSearchInput input) async {
    final repository = _repository;
    final updated = await repository.update(id, input);
    _show(
      repository,
      (searches) => [
        for (final search in searches)
          if (search.id == id) updated else search,
      ],
    );
  }

  Future<void> remove(String id) async {
    final repository = _repository;
    await repository.delete(id);
    _show(
      repository,
      (searches) => [
        for (final search in searches)
          if (search.id != id) search,
      ],
    );
  }
}

/// Counts how often a saved search was opened. A screen under the Search
/// preferences route compares it before and after, because the search itself
/// can not tell: the opened search may equal the one that was already applied.
class SavedSearchOpensNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void record() => state++;
}

final savedSearchOpensProvider =
    NotifierProvider<SavedSearchOpensNotifier, int>(
      SavedSearchOpensNotifier.new,
    );

/// No automatic retry: a failed load shows an error with a Retry button.
final savedSearchesProvider =
    AsyncNotifierProvider<SavedSearchesNotifier, List<SavedSearch>>(
      SavedSearchesNotifier.new,
      retry: (retryCount, error) => null,
    );
