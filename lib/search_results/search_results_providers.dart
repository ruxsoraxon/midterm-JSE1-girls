import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/listing_sort.dart';
import '../data/supabase_listing_repository.dart' show UniversityCampus;
import '../explore/explore_providers.dart';

/// The sort the student picked. It lives for the whole app session, so it is
/// still selected when they come back to the results.
class SearchSortNotifier extends Notifier<ListingSort> {
  @override
  ListingSort build() => ListingSort.newest;

  void select(ListingSort value) => state = value;
}

final searchSortProvider = NotifierProvider<SearchSortNotifier, ListingSort>(
  SearchSortNotifier.new,
);

/// The campus used as the distance reference. `null` means no campus, so no
/// distances are shown. Kept for the whole app session like the sort.
class SelectedCampusNotifier extends Notifier<UniversityCampus?> {
  @override
  UniversityCampus? build() => null;

  void select(UniversityCampus campus) => state = campus;

  /// Removes the campus. "Nearest first" needs a campus, so that sort goes
  /// back to newest first.
  void clear() {
    state = null;
    if (ref.read(searchSortProvider) == ListingSort.nearest) {
      ref.read(searchSortProvider.notifier).select(ListingSort.newest);
    }
  }
}

final selectedCampusProvider =
    NotifierProvider<SelectedCampusNotifier, UniversityCampus?>(
      SelectedCampusNotifier.new,
    );

/// The sort actually applied. "Nearest first" needs a campus, so without one
/// the results fall back to newest first.
final effectiveSearchSortProvider = Provider<ListingSort>((ref) {
  final sort = ref.watch(searchSortProvider);
  final campus = ref.watch(selectedCampusProvider);
  if (sort == ListingSort.nearest && campus == null) {
    return ListingSort.newest;
  }
  return sort;
});

/// The Explore search and filters (query, rent, audience), sorted, with the
/// distance to the selected campus. Loading and error states come from the
/// listing data source through [exploreListingsProvider].
final searchResultsProvider = Provider<AsyncValue<List<SearchResult>>>((ref) {
  final sort = ref.watch(effectiveSearchSortProvider);
  final campus = ref.watch(selectedCampusProvider);
  return ref
      .watch(exploreListingsProvider)
      .whenData(
        (listings) => sortListings(listings, sort: sort, campus: campus),
      );
});
