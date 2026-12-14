import 'package:flutter_test/flutter_test.dart';

import 'package:real_landlords_for_students/data/listing_repository.dart';
import 'package:real_landlords_for_students/data/listing_sort.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';
import 'package:real_landlords_for_students/formatters.dart';
import 'package:real_landlords_for_students/models/listing.dart';

Listing _listing(
  String id, {
  required int rent,
  required DateTime createdAt,
  double? latitude,
  double? longitude,
}) {
  return Listing(
    id: id,
    landlordId: 'landlord_1',
    title: 'Room $id',
    description: 'A room for students.',
    district: 'Chilonzor',
    address: 'Test street 1',
    monthlyRentUzs: rent,
    roomCount: 1,
    propertyType: 'Apartment',
    amenities: const [],
    photoUrls: const [],
    isAvailable: true,
    createdAt: createdAt,
    latitude: latitude,
    longitude: longitude,
  );
}

const _campusA = UniversityCampus(
  id: 'campus_a',
  universityId: 'university_a',
  universityName: 'Campus A',
  name: 'Campus A',
  address: 'Tashkent',
  latitude: 41.3160596,
  longitude: 69.2928968,
);

const _campusB = UniversityCampus(
  id: 'campus_b',
  universityId: 'university_b',
  universityName: 'Campus B',
  name: 'Campus B',
  address: 'Tashkent',
  latitude: 41.3284784,
  longitude: 69.4257205,
);

// Distances from campus A: near 0.44 km, mid 2.39 km, far 11.18 km.
// Distances from campus B: far 0.00 km, mid 8.91 km, near 11.13 km.
final _near = _listing(
  'near',
  rent: 3000000,
  createdAt: DateTime(2026, 10, 10),
  latitude: 41.3200,
  longitude: 69.2929,
);
final _mid = _listing(
  'mid',
  rent: 2000000,
  createdAt: DateTime(2026, 10, 20),
  latitude: 41.3246,
  longitude: 69.3191,
);
final _far = _listing(
  'far',
  rent: 4000000,
  createdAt: DateTime(2026, 10, 30),
  latitude: 41.3285,
  longitude: 69.4257,
);
final _unlocated = _listing(
  'none',
  rent: 1000000,
  createdAt: DateTime(2026, 11, 5),
);
final _all = [_near, _mid, _far, _unlocated];

List<String> _ids(List<SearchResult> results) => [
  for (final result in results) result.listing.id,
];

void main() {
  group('straightLineDistanceKm', () {
    test('is zero for the same point', () {
      expect(
        straightLineDistanceKm(
          fromLatitude: 41.3,
          fromLongitude: 69.2,
          toLatitude: 41.3,
          toLongitude: 69.2,
        ),
        0,
      );
    });

    test('measures about 2.39 km between two Tashkent campuses', () {
      final km = straightLineDistanceKm(
        fromLatitude: 41.3160596,
        fromLongitude: 69.2928968,
        toLatitude: 41.3246027,
        toLongitude: 69.319148,
      );
      expect(km, closeTo(2.39, 0.02));
    });

    test('is the same in both directions', () {
      double between(double a, double b, double c, double d) =>
          straightLineDistanceKm(
            fromLatitude: a,
            fromLongitude: b,
            toLatitude: c,
            toLongitude: d,
          );
      expect(
        between(41.31, 69.29, 41.33, 69.42),
        closeTo(between(41.33, 69.42, 41.31, 69.29), 1e-9),
      );
    });
  });

  group('distanceToCampusKm', () {
    test('is null for a listing without coordinates', () {
      expect(distanceToCampusKm(_unlocated, _campusA), isNull);
    });

    test('is null when only one coordinate is missing', () {
      final half = _listing(
        'half',
        rent: 1,
        createdAt: DateTime(2026, 1, 1),
        latitude: 41.3,
      );
      expect(distanceToCampusKm(half, _campusA), isNull);
    });

    test('is measured per campus, so a room can be near several', () {
      expect(distanceToCampusKm(_near, _campusA), closeTo(0.44, 0.02));
      expect(distanceToCampusKm(_near, _campusB), closeTo(11.13, 0.05));
    });
  });

  group('sortListings', () {
    test('newest puts the most recent listing first', () {
      final results = sortListings(_all, sort: ListingSort.newest);
      expect(_ids(results), ['none', 'far', 'mid', 'near']);
    });

    test('rent sorts from the cheapest to the most expensive', () {
      final results = sortListings(_all, sort: ListingSort.rentLowToHigh);
      expect(_ids(results), ['none', 'mid', 'near', 'far']);
    });

    test('rent high to low sorts from the most expensive to the cheapest', () {
      final results = sortListings(_all, sort: ListingSort.rentHighToLow);
      expect(_ids(results), ['far', 'near', 'mid', 'none']);
    });

    test('rent high to low breaks ties by the newest listing', () {
      final older = _listing(
        'older',
        rent: 2000000,
        createdAt: DateTime(2026, 9, 1),
      );
      final results = sortListings([
        older,
        _mid,
      ], sort: ListingSort.rentHighToLow);
      expect(_ids(results), ['mid', 'older']);
    });

    test('rent ties are broken by the newest listing', () {
      final older = _listing(
        'older',
        rent: 2000000,
        createdAt: DateTime(2026, 9, 1),
      );
      final results = sortListings([
        older,
        _mid,
      ], sort: ListingSort.rentLowToHigh);
      expect(_ids(results), ['mid', 'older']);
    });

    test('nearest puts the closest first and unlocated listings last', () {
      final results = sortListings(
        _all,
        sort: ListingSort.nearest,
        campus: _campusA,
      );
      expect(_ids(results), ['near', 'mid', 'far', 'none']);
      expect(results.last.distanceKm, isNull);
    });

    test('changing the campus changes the distances and the order', () {
      final results = sortListings(
        _all,
        sort: ListingSort.nearest,
        campus: _campusB,
      );
      expect(_ids(results), ['far', 'mid', 'near', 'none']);
      expect(results.first.distanceKm, closeTo(0, 0.01));
      expect(results[1].distanceKm, closeTo(8.91, 0.05));
    });

    test(
      'several unlocated listings keep newest-first order after located',
      () {
        final unlocatedOlder = _listing(
          'none_old',
          rent: 1,
          createdAt: DateTime(2026, 8, 1),
        );
        final results = sortListings(
          [unlocatedOlder, _unlocated, _near],
          sort: ListingSort.nearest,
          campus: _campusA,
        );
        expect(_ids(results), ['near', 'none', 'none_old']);
      },
    );

    test('distances are attached for any sort when a campus is given', () {
      final results = sortListings(
        _all,
        sort: ListingSort.rentLowToHigh,
        campus: _campusA,
      );
      final byId = {for (final r in results) r.listing.id: r.distanceKm};
      expect(byId['near'], closeTo(0.44, 0.02));
      expect(byId['none'], isNull);
    });

    test('no campus means no distances, and nearest falls back to newest', () {
      final results = sortListings(_all, sort: ListingSort.nearest);
      expect(results.every((result) => result.distanceKm == null), isTrue);
      expect(_ids(results), ['none', 'far', 'mid', 'near']);
    });

    test('does not change the list it was given', () {
      final input = List<Listing>.of(_all);
      sortListings(input, sort: ListingSort.rentLowToHigh);
      expect(input, _all);
    });
  });

  group('sortCampusesByName', () {
    UniversityCampus campus(String id, String university, [String? name]) =>
        UniversityCampus(
          id: id,
          universityId: 'u_$id',
          universityName: university,
          name: name ?? university,
          address: 'Tashkent',
          latitude: 41.3,
          longitude: 69.2,
        );

    test('orders by university name, ignoring case', () {
      final sorted = sortCampusesByName([
        campus('1', 'tashkent State University of Law'),
        campus('2', 'Central Asian University'),
        campus('3', 'New Uzbekistan University'),
      ]);
      expect([for (final c in sorted) c.id], ['2', '3', '1']);
    });

    test('orders campuses of one university by campus name', () {
      final sorted = sortCampusesByName([
        campus('1', 'Same University', 'North campus'),
        campus('2', 'Same University', 'East campus'),
      ]);
      expect([for (final c in sorted) c.id], ['2', '1']);
    });

    test('does not change the list it was given', () {
      final input = [campus('1', 'B University'), campus('2', 'A University')];
      sortCampusesByName(input);
      expect([for (final c in input) c.id], ['1', '2']);
    });
  });

  group('sample campuses', () {
    test('lists the supported universities with valid coordinates', () {
      final campuses = ListingRepository().getActiveCampuses();
      expect(campuses, hasLength(11));
      expect(campuses.map((campus) => campus.universityName).toSet(), {
        'Westminster International University in Tashkent',
        'Tashkent University of Information Technologies named after Muhammad al-Khwarizmi',
        'New Uzbekistan University',
        'Inha University in Tashkent',
        'Turin Polytechnic University in Tashkent',
        'National University of Uzbekistan',
        'Tashkent State University of Economics',
        'Tashkent State University of Law',
        'University of World Economy and Diplomacy',
        'Central Asian University in Tashkent',
        'Islom Karimov Tashkent State Technical University',
      });
      for (final campus in campuses) {
        expect(campus.latitude, inInclusiveRange(41, 42), reason: campus.id);
        expect(campus.longitude, inInclusiveRange(69, 70), reason: campus.id);
      }
      expect(campuses.map((c) => c.id).toSet().length, campuses.length);
    });
  });

  group('formatDistanceKm', () {
    test('shows metres under 1 km, rounded to 10 m', () {
      expect(formatDistanceKm(0.438), '≈ 440 m');
    });

    test('shows kilometres with one decimal from 1 km', () {
      expect(formatDistanceKm(2.385), '≈ 2.4 km');
      expect(formatDistanceKm(11.176), '≈ 11.2 km');
    });

    test('rounds up to 1.0 km instead of showing 1000 m', () {
      expect(formatDistanceKm(0.996), '≈ 1.0 km');
    });

    test('shows a very short distance as less than 10 m', () {
      expect(formatDistanceKm(0.003), '< 10 m');
    });
  });
}
