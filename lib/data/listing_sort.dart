import 'dart:math' as math;

import '../models/listing.dart';
import 'supabase_listing_repository.dart' show UniversityCampus;

/// How the search results are ordered.
enum ListingSort {
  newest('Newest first'),
  rentLowToHigh('Rent: low to high'),
  rentHighToLow('Rent: high to low'),
  nearest('Nearest first');

  final String label;

  const ListingSort(this.label);
}

/// One listing in the results, with its approximate distance to the selected
/// campus. [distanceKm] is null when no campus is selected or when the listing
/// has no coordinates.
class SearchResult {
  const SearchResult({required this.listing, this.distanceKm});

  final Listing listing;
  final double? distanceKm;
}

const double _earthRadiusKm = 6371.0;

/// Great-circle ("straight-line") distance between two points, in kilometres.
double straightLineDistanceKm({
  required double fromLatitude,
  required double fromLongitude,
  required double toLatitude,
  required double toLongitude,
}) {
  final fromLat = _radians(fromLatitude);
  final toLat = _radians(toLatitude);
  final deltaLat = _radians(toLatitude - fromLatitude);
  final deltaLon = _radians(toLongitude - fromLongitude);
  final a =
      math.pow(math.sin(deltaLat / 2), 2) +
      math.cos(fromLat) *
          math.cos(toLat) *
          math.pow(math.sin(deltaLon / 2), 2);
  return 2 * _earthRadiusKm * math.asin(math.sqrt(a.toDouble()));
}

double _radians(double degrees) => degrees * math.pi / 180;

/// Distance from [listing] to [campus], or null if the listing has no
/// coordinates.
double? distanceToCampusKm(Listing listing, UniversityCampus campus) {
  final latitude = listing.latitude;
  final longitude = listing.longitude;
  if (latitude == null || longitude == null) return null;
  return straightLineDistanceKm(
    fromLatitude: campus.latitude,
    fromLongitude: campus.longitude,
    toLatitude: latitude,
    toLongitude: longitude,
  );
}

/// Orders [listings] and attaches the distance to [campus] when one is given.
///
/// - [ListingSort.newest]: most recently created first.
/// - [ListingSort.rentLowToHigh]: cheapest first, newest first on equal rent.
/// - [ListingSort.rentHighToLow]: most expensive first, newest first on equal
///   rent.
/// - [ListingSort.nearest]: closest to [campus] first. Listings without
///   coordinates come after every located listing. Without a campus there is
///   no distance to compare, so this falls back to newest first.
List<SearchResult> sortListings(
  List<Listing> listings, {
  required ListingSort sort,
  UniversityCampus? campus,
}) {
  final results = [
    for (final listing in listings)
      SearchResult(
        listing: listing,
        distanceKm: campus == null ? null : distanceToCampusKm(listing, campus),
      ),
  ];

  int newestFirst(SearchResult a, SearchResult b) {
    final byDate = b.listing.createdAt.compareTo(a.listing.createdAt);
    return byDate != 0 ? byDate : a.listing.id.compareTo(b.listing.id);
  }

  switch (sort) {
    case ListingSort.newest:
      results.sort(newestFirst);
    case ListingSort.rentLowToHigh:
      results.sort((a, b) {
        final byRent = a.listing.monthlyRentUzs.compareTo(
          b.listing.monthlyRentUzs,
        );
        return byRent != 0 ? byRent : newestFirst(a, b);
      });
    case ListingSort.rentHighToLow:
      results.sort((a, b) {
        final byRent = b.listing.monthlyRentUzs.compareTo(
          a.listing.monthlyRentUzs,
        );
        return byRent != 0 ? byRent : newestFirst(a, b);
      });
    case ListingSort.nearest:
      results.sort((a, b) {
        final distanceA = a.distanceKm;
        final distanceB = b.distanceKm;
        if (distanceA != null && distanceB != null) {
          final byDistance = distanceA.compareTo(distanceB);
          return byDistance != 0 ? byDistance : newestFirst(a, b);
        }
        if (distanceA != null) return -1;
        if (distanceB != null) return 1;
        return newestFirst(a, b);
      });
  }
  return List.unmodifiable(results);
}

/// Campuses in alphabetical order by university name (ignoring case).
List<UniversityCampus> sortCampusesByName(List<UniversityCampus> campuses) {
  return [...campuses]..sort((a, b) {
    final byUniversity = a.universityName.toLowerCase().compareTo(
      b.universityName.toLowerCase(),
    );
    return byUniversity != 0
        ? byUniversity
        : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
}
