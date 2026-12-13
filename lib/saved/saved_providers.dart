import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../data/listing_repository.dart';
import '../data/supabase_listing_repository.dart';
import '../models/listing.dart';
import 'saved_repository.dart';

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final savedListingsRepositoryProvider = Provider<SavedListingsRepository>((
  ref,
) {
  final config = ref.watch(supabaseConfigProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  final localRepo = LocalSavedListingsRepository(prefs);
  if (config == null) {
    return localRepo;
  }
  return SupabaseSavedListingsRepository(
    clientFactory: (accessToken) =>
        SupabaseRestClient(config: config, accessToken: accessToken),
    localCache: localRepo,
  );
});

class SavedListingsNotifier extends Notifier<Set<String>> {
  String? _trackedUserId;

  @override
  Set<String> build() {
    final session = ref.watch(authSessionProvider);
    final nextUserId = session?.userId;
    if (_trackedUserId != nextUserId) {
      _trackedUserId = nextUserId;
      unawaited(_reloadFromRepository(session));
    }
    return const <String>{};
  }

  Future<void> _reloadFromRepository(AuthSession? session) async {
    final repo = ref.read(savedListingsRepositoryProvider);
    try {
      final loaded = await repo.loadSavedIds(session: session);
      if (_trackedUserId == session?.userId) {
        state = Set<String>.from(loaded);
      }
    } catch (_) {
      // Keep current state if offline or unauthenticated in sample/test mode.
    }
  }

  Future<void> toggle(String listingId) async {
    if (state.contains(listingId)) {
      await unsave(listingId);
    } else {
      await save(listingId);
    }
  }

  Future<void> save(String listingId) async {
    if (state.contains(listingId)) return;
    final previous = state;
    state = {...state, listingId};
    final session = ref.read(authSessionProvider);
    final repo = ref.read(savedListingsRepositoryProvider);
    try {
      await repo.saveListing(listingId, session: session);
    } catch (_) {
      state = previous;
    }
  }

  Future<void> unsave(String listingId) async {
    if (!state.contains(listingId)) return;
    final previous = state;
    state = {...state}..remove(listingId);
    final session = ref.read(authSessionProvider);
    final repo = ref.read(savedListingsRepositoryProvider);
    try {
      await repo.unsaveListing(listingId, session: session);
    } catch (_) {
      state = previous;
    }
  }

  void clear() {
    if (state.isEmpty) return;
    state = const <String>{};
  }
}

final savedListingIdsProvider =
    NotifierProvider<SavedListingsNotifier, Set<String>>(
      SavedListingsNotifier.new,
    );

final isListingSavedProvider = Provider.family<bool, String>((ref, listingId) {
  return ref.watch(savedListingIdsProvider).contains(listingId);
});

final savedListingsProvider = Provider<List<Listing>>((ref) {
  final savedIds = ref.watch(savedListingIdsProvider);
  if (savedIds.isEmpty) return const <Listing>[];

  final asyncListings = ref.watch(loadListingsProvider);
  final listings =
      asyncListings.asData?.value ??
      ref.watch(listingRepositoryProvider).getAllListings();

  final byId = {for (final listing in listings) listing.id: listing};
  final result = <Listing>[];
  for (final id in savedIds) {
    final listing = byId[id];
    if (listing != null) {
      result.add(listing);
    }
  }
  return List.unmodifiable(result);
});
