import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:real_landlords_for_students/data/listing_repository.dart';
import 'package:real_landlords_for_students/explore/explore_screen.dart';
import 'package:real_landlords_for_students/models/listing.dart';

Listing _listing({
  required String id,
  required String title,
  required String district,
  required int rent,
  required ListingAudience audience,
}) {
  return Listing(
    id: id,
    landlordId: 'landlord_1',
    title: title,
    description: 'A room for students.',
    district: district,
    address: 'Test street 1',
    monthlyRentUzs: rent,
    roomCount: 1,
    propertyType: 'Apartment',
    amenities: const [],
    photoUrls: const [],
    isAvailable: true,
    createdAt: DateTime(2026, 10, 1),
    latitude: 41.3,
    longitude: 69.2,
    forWhom: audience,
  );
}

final _testListings = [
  _listing(
    id: 'a',
    title: 'Room A',
    district: 'Chilonzor',
    rent: 2000000,
    audience: ListingAudience.girls,
  ),
  _listing(
    id: 'b',
    title: 'Room B',
    district: 'Yunusobod',
    rent: 3000000,
    audience: ListingAudience.boys,
  ),
  _listing(
    id: 'c',
    title: 'Room C',
    district: 'Chilonzor',
    rent: 4000000,
    audience: ListingAudience.studentsWelcome,
  ),
  _listing(
    id: 'd',
    title: 'Room D',
    district: 'Chilonzor',
    rent: 5000000,
    audience: ListingAudience.girls,
  ),
];

Future<void> _pumpExplore(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        listingRepositoryProvider.overrideWithValue(
          ListingRepository(landlords: const [], listings: _testListings),
        ),
      ],
      child: const MaterialApp(home: ExploreScreen()),
    ),
  );
}

void _expectVisible(Set<String> titles) {
  for (final title in ['Room A', 'Room B', 'Room C', 'Room D']) {
    expect(
      find.text(title),
      titles.contains(title) ? findsOneWidget : findsNothing,
      reason: title,
    );
  }
}

Future<void> _enterMaxRent(WidgetTester tester, String value) async {
  await tester.enterText(
    find.byKey(const Key('explore_max_rent_field')),
    value,
  );
  await tester.pump();
}

void main() {
  group('Explore filters', () {
    testWidgets('shows every listing when no filter is set', (tester) async {
      await _pumpExplore(tester);

      _expectVisible({'Room A', 'Room B', 'Room C', 'Room D'});
      expect(
        find.byKey(const Key('explore_clear_filters_button')),
        findsNothing,
      );
    });

    testWidgets('filters by maximum monthly rent (limit is inclusive)', (
      tester,
    ) async {
      await _pumpExplore(tester);

      await _enterMaxRent(tester, '3000000');
      _expectVisible({'Room A', 'Room B'});

      await _enterMaxRent(tester, '3.5M');
      _expectVisible({'Room A', 'Room B'});

      await _enterMaxRent(tester, '4M');
      _expectVisible({'Room A', 'Room B', 'Room C'});
    });

    for (final audience in ListingAudience.values) {
      testWidgets('filters by audience: ${audience.name}', (tester) async {
        await _pumpExplore(tester);

        await tester.tap(find.byKey(Key('explore_audience_${audience.name}')));
        await tester.pump();

        final expected = _testListings
            .where((listing) => listing.forWhom == audience)
            .map((listing) => listing.title)
            .toSet();
        _expectVisible(expected);
      });
    }

    testWidgets('studentsWelcome shows only studentsWelcome listings', (
      tester,
    ) async {
      await _pumpExplore(tester);

      await tester.tap(
        find.byKey(
          Key('explore_audience_${ListingAudience.studentsWelcome.name}'),
        ),
      );
      await tester.pump();

      _expectVisible({'Room C'});
    });

    testWidgets('deselecting the audience shows all categories again', (
      tester,
    ) async {
      await _pumpExplore(tester);
      final girlsChip = find.byKey(
        Key('explore_audience_${ListingAudience.girls.name}'),
      );

      await tester.tap(girlsChip);
      await tester.pump();
      _expectVisible({'Room A', 'Room D'});

      await tester.tap(girlsChip);
      await tester.pump();
      _expectVisible({'Room A', 'Room B', 'Room C', 'Room D'});
    });

    testWidgets('there is no "All" audience choice', (tester) async {
      await _pumpExplore(tester);

      expect(find.byType(ChoiceChip), findsNWidgets(3));
      expect(find.text('All'), findsNothing);
    });

    testWidgets('combines rent and audience filters', (tester) async {
      await _pumpExplore(tester);

      await _enterMaxRent(tester, '4500000');
      await tester.tap(
        find.byKey(Key('explore_audience_${ListingAudience.girls.name}')),
      );
      await tester.pump();

      _expectVisible({'Room A'});
    });

    testWidgets('shows an empty state when nothing matches', (tester) async {
      await _pumpExplore(tester);

      await _enterMaxRent(tester, '1000000');

      _expectVisible({});
      expect(find.text('No listings match your filters'), findsOneWidget);
      expect(
        find.byKey(const Key('explore_empty_clear_filters_button')),
        findsOneWidget,
      );
    });

    testWidgets('shows an empty state for an audience and rent mismatch', (
      tester,
    ) async {
      await _pumpExplore(tester);

      await _enterMaxRent(tester, '2500000');
      await tester.tap(
        find.byKey(Key('explore_audience_${ListingAudience.boys.name}')),
      );
      await tester.pump();

      _expectVisible({});
      expect(find.text('No listings match your filters'), findsOneWidget);
    });

    testWidgets('clearing filters restores the current text search', (
      tester,
    ) async {
      await _pumpExplore(tester);

      await tester.enterText(
        find.byKey(const Key('explore_search_field')),
        'chilonzor',
      );
      await tester.pump();
      _expectVisible({'Room A', 'Room C', 'Room D'});

      await _enterMaxRent(tester, '2500000');
      await tester.tap(
        find.byKey(Key('explore_audience_${ListingAudience.girls.name}')),
      );
      await tester.pump();
      _expectVisible({'Room A'});

      await tester.tap(find.byKey(const Key('explore_clear_filters_button')));
      await tester.pump();

      _expectVisible({'Room A', 'Room C', 'Room D'});
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('explore_search_field')))
            .controller!
            .text,
        'chilonzor',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('explore_max_rent_field')))
            .controller!
            .text,
        isEmpty,
      );
      expect(
        find.byKey(const Key('explore_clear_filters_button')),
        findsNothing,
      );
    });

    testWidgets('clear filters from the empty state restores the list', (
      tester,
    ) async {
      await _pumpExplore(tester);

      await _enterMaxRent(tester, '1000000');
      await tester.tap(
        find.byKey(const Key('explore_empty_clear_filters_button')),
      );
      await tester.pump();

      _expectVisible({'Room A', 'Room B', 'Room C', 'Room D'});
    });

    testWidgets('shows the parsed rent with spaces between 3 digits', (
      tester,
    ) async {
      await _pumpExplore(tester);
      expect(find.text('Amount in UZS'), findsOneWidget);

      await _enterMaxRent(tester, '3500000');
      expect(find.text('Up to 3 500 000 UZS / month'), findsOneWidget);

      await _enterMaxRent(tester, '4M');
      expect(find.text('Up to 4 000 000 UZS / month'), findsOneWidget);

      await _enterMaxRent(tester, '');
      expect(find.text('Amount in UZS'), findsOneWidget);
    });

    testWidgets('invalid rent text shows an error and applies no limit', (
      tester,
    ) async {
      await _pumpExplore(tester);

      await _enterMaxRent(tester, 'abc');

      expect(find.textContaining('Enter digits'), findsOneWidget);
      _expectVisible({'Room A', 'Room B', 'Room C', 'Room D'});
    });
  });
}
