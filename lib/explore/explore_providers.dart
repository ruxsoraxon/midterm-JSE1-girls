import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/listing_repository.dart';
import '../models/listing.dart';

class ExploreQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;

  void clear() => state = '';
}

final exploreQueryProvider = NotifierProvider<ExploreQueryNotifier, String>(
  ExploreQueryNotifier.new,
);

/// Maximum monthly rent in UZS. `null` means no rent limit.
class ExploreMaxRentNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void setMaxRent(int? value) => state = value;

  void clear() => state = null;
}

final exploreMaxRentProvider = NotifierProvider<ExploreMaxRentNotifier, int?>(
  ExploreMaxRentNotifier.new,
);

/// Selected audience category. `null` (nothing selected) means every category.
class ExploreAudienceNotifier extends Notifier<ListingAudience?> {
  @override
  ListingAudience? build() => null;

  void select(ListingAudience? value) => state = value;

  void clear() => state = null;
}

final exploreAudienceProvider =
    NotifierProvider<ExploreAudienceNotifier, ListingAudience?>(
      ExploreAudienceNotifier.new,
    );

/// True when a rent limit or an audience category is active.
final exploreHasFiltersProvider = Provider<bool>((ref) {
  return ref.watch(exploreMaxRentProvider) != null ||
      ref.watch(exploreAudienceProvider) != null;
});

final exploreListingsProvider = Provider<AsyncValue<List<Listing>>>((ref) {
  final query = ref.watch(exploreQueryProvider);
  final maxRent = ref.watch(exploreMaxRentProvider);
  final audience = ref.watch(exploreAudienceProvider);
  return ref
      .watch(loadListingsProvider)
      .whenData(
        (listings) => ListingRepository(listings: listings).searchListings(
          query: query,
          maxMonthlyRentUzs: maxRent,
          forWhom: audience,
        ),
      );
});
