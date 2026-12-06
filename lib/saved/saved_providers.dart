import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/listing_repository.dart';
import '../models/listing.dart';

class SavedListingsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void toggle(String listingId) {
    final updated = Set<String>.from(state);
    if (!updated.add(listingId)) {
      updated.remove(listingId);
    }
    state = updated;
  }

  void save(String listingId) {
    if (state.contains(listingId)) return;
    state = {...state, listingId};
  }

  void unsave(String listingId) {
    if (!state.contains(listingId)) return;
    state = {...state}..remove(listingId);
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

  final repository = ref.watch(listingRepositoryProvider);
  final result = <Listing>[];
  for (final id in savedIds) {
    final listing = repository.getListingById(id);
    if (listing != null) {
      result.add(listing);
    }
  }
  return List.unmodifiable(result);
});
