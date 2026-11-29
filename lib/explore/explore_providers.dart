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

final exploreListingsProvider = Provider<List<Listing>>((ref) {
  final repository = ref.watch(listingRepositoryProvider);
  final query = ref.watch(exploreQueryProvider);
  return repository.searchListings(query: query);
});
