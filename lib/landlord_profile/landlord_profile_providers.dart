import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/listing_repository.dart';
import '../data/supabase_listing_repository.dart';
import '../models/landlord.dart';
import '../models/listing.dart';
import 'trust_explanation.dart';

/// Everything the landlord profile screen shows for one landlord.
class LandlordProfile {
  final Landlord landlord;
  final List<Listing> listings;
  final int activePostingCount;
  final TrustExplanation trust;

  const LandlordProfile({
    required this.landlord,
    required this.listings,
    required this.activePostingCount,
    required this.trust,
  });
}

/// Builds the profile for a landlord id, or null when the id is unknown.
final landlordProfileProvider = Provider.family<LandlordProfile?, String>((
  ref,
  landlordId,
) {
  final repository = ref.watch(listingRepositoryProvider);
  final landlord = repository.getLandlordById(landlordId);
  if (landlord == null) return null;

  final listings = repository.getListingsByLandlord(landlordId);
  final activePostingCount = listings
      .where((listing) => listing.isAvailable)
      .length;

  return LandlordProfile(
    landlord: landlord,
    listings: listings,
    activePostingCount: activePostingCount,
    trust: explainTrust(activePostingCount),
  );
});

final landlordProfileDetailsProvider =
    FutureProvider.family<LandlordProfile?, String>((ref, landlordId) async {
      final remote = ref.watch(supabaseListingRepositoryProvider);
      if (remote == null) {
        return ref.watch(landlordProfileProvider(landlordId));
      }

      final landlord = await remote.getLandlordProfile(landlordId);
      if (landlord == null) return null;
      final listings = await remote.getListings();
      final ownedListings = listings
          .where(
            (listing) =>
                listing.landlordId == landlordId && listing.isAvailable,
          )
          .toList(growable: false);
      return LandlordProfile(
        landlord: landlord,
        listings: ownedListings,
        activePostingCount: ownedListings.length,
        trust: explainTrust(ownedListings.length),
      );
    });

/// Public listings are already restricted to published and available rows.
final landlordActiveListingsProvider =
    FutureProvider.family<List<Listing>, String>((ref, landlordId) async {
      final listings = await ref.watch(loadListingsProvider.future);
      return listings
          .where(
            (listing) =>
                listing.landlordId == landlordId && listing.isAvailable,
          )
          .toList(growable: false);
    });

final landlordTrustExplanationProvider =
    FutureProvider.family<TrustExplanation, String>((ref, landlordId) async {
      final listings = await ref.watch(
        landlordActiveListingsProvider(landlordId).future,
      );
      return explainTrust(listings.length);
    });
