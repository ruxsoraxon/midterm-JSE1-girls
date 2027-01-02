import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:real_landlords_for_students/data/listing_repository.dart';
import 'package:real_landlords_for_students/explore/explore_providers.dart';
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
  await tester.pumpAndSettle();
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

/// Opens the unit menu in the rent field and picks the unit with [key].
Future<void> _selectUnit(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(const Key('explore_rent_unit')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

String _unitLabel(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('explore_rent_unit_label'))).data!;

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

    testWidgets('the fields follow changes made on other screens', (
      tester,
    ) async {
      await _pumpExplore(tester);
      await _enterMaxRent(tester, '3000000');
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ExploreScreen)),
      );
      String text(String key) =>
          tester.widget<TextField>(find.byKey(Key(key))).controller!.text;

      // What Apply on the Filters route does.
      container.read(exploreQueryProvider.notifier).setQuery('chilonzor');
      container.read(exploreMaxRentProvider.notifier).setMaxRent(4000000);
      await tester.pumpAndSettle();
      expect(text('explore_search_field'), 'chilonzor');
      expect(text('explore_max_rent_field'), '4000000');

      container.read(exploreMaxRentProvider.notifier).clear();
      await tester.pumpAndSettle();
      expect(text('explore_max_rent_field'), isEmpty);
    });

    testWidgets('filters by maximum monthly rent (limit is inclusive)', (
      tester,
    ) async {
      await _pumpExplore(tester);

      await _enterMaxRent(tester, '3000000');
      _expectVisible({'Room A', 'Room B'});

      await _enterMaxRent(tester, '3500000');
      _expectVisible({'Room A', 'Room B'});

      await _enterMaxRent(tester, '4000000');
      _expectVisible({'Room A', 'Room B', 'Room C'});
    });

    testWidgets('filters by maximum monthly rent entered in millions', (
      tester,
    ) async {
      await _pumpExplore(tester);
      await _selectUnit(tester, 'explore_rent_unit_millions');

      await _enterMaxRent(tester, '3.5');
      _expectVisible({'Room A', 'Room B'});

      await _enterMaxRent(tester, '3,5');
      _expectVisible({'Room A', 'Room B'});

      await _enterMaxRent(tester, '4');
      _expectVisible({'Room A', 'Room B', 'Room C'});
    });

    testWidgets('uses a numeric keyboard for the rent field', (tester) async {
      await _pumpExplore(tester);
      TextField rentField() => tester.widget<TextField>(
        find.byKey(const Key('explore_max_rent_field')),
      );

      expect(rentField().keyboardType, TextInputType.number);

      await _selectUnit(tester, 'explore_rent_unit_millions');
      expect(
        rentField().keyboardType,
        const TextInputType.numberWithOptions(decimal: true),
      );
    });

    testWidgets('switching the unit keeps the same rent limit', (tester) async {
      await _pumpExplore(tester);
      TextField rentField() => tester.widget<TextField>(
        find.byKey(const Key('explore_max_rent_field')),
      );

      expect(_unitLabel(tester), 'UZS');

      await _enterMaxRent(tester, '3500000');
      await _selectUnit(tester, 'explore_rent_unit_millions');
      expect(_unitLabel(tester), 'Millions');
      expect(rentField().controller!.text, '3.5');
      _expectVisible({'Room A', 'Room B'});

      await _selectUnit(tester, 'explore_rent_unit_uzs');
      expect(_unitLabel(tester), 'UZS');
      expect(rentField().controller!.text, '3500000');
      _expectVisible({'Room A', 'Room B'});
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
      // One reset action only: the inline one, not a second one in the
      // empty state.
      expect(find.text('Clear filters'), findsOneWidget);
      expect(
        find.byKey(const Key('explore_clear_filters_button')),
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

    testWidgets('clear filters after a no-match result restores the list', (
      tester,
    ) async {
      await _pumpExplore(tester);

      await _enterMaxRent(tester, '1000000');
      await tester.tap(find.byKey(const Key('explore_clear_filters_button')));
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

      await _selectUnit(tester, 'explore_rent_unit_millions');
      await _enterMaxRent(tester, '4');
      expect(find.text('Up to 4 000 000 UZS / month'), findsOneWidget);

      await _enterMaxRent(tester, '');
      expect(find.text('Amount in millions of UZS'), findsOneWidget);
    });

    group('an invalid rent', () {
      VoidCallback? onSeeResults(WidgetTester tester) => tester
          .widget<FilledButton>(
            find.byKey(const Key('explore_see_results_button')),
          )
          .onPressed;
      String rentText(WidgetTester tester) => tester
          .widget<TextField>(find.byKey(const Key('explore_max_rent_field')))
          .controller!
          .text;

      testWidgets('keeps the last valid limit and blocks See results', (
        tester,
      ) async {
        await _pumpExplore(tester);
        await _enterMaxRent(tester, '3000000');
        _expectVisible({'Room A', 'Room B'});

        await _enterMaxRent(tester, '0');

        // The rooms above the limit do not come back.
        _expectVisible({'Room A', 'Room B'});
        expect(
          find.text(
            'Enter an amount above 0, for example 3500000. '
            'Still showing up to 3 000 000 UZS / month.',
          ),
          findsOneWidget,
        );
        expect(onSeeResults(tester), isNull);

        await _enterMaxRent(tester, '4000000');
        _expectVisible({'Room A', 'Room B', 'Room C'});
        expect(onSeeResults(tester), isNotNull);
      });

      testWidgets('can be emptied to remove the limit', (tester) async {
        await _pumpExplore(tester);
        await _enterMaxRent(tester, '3000000');
        await _enterMaxRent(tester, '0');
        await _enterMaxRent(tester, '');

        _expectVisible({'Room A', 'Room B', 'Room C', 'Room D'});
        expect(onSeeResults(tester), isNotNull);
      });

      testWidgets('can be cleared when no limit was set', (tester) async {
        await _pumpExplore(tester);
        await _enterMaxRent(tester, '0');

        await tester.tap(find.byKey(const Key('explore_clear_filters_button')));
        await tester.pumpAndSettle();

        expect(rentText(tester), isEmpty);
        expect(onSeeResults(tester), isNotNull);
      });

      testWidgets('is replaced by the kept limit when the unit changes', (
        tester,
      ) async {
        await _pumpExplore(tester);
        await _enterMaxRent(tester, '3000000');
        await _enterMaxRent(tester, '0');

        await _selectUnit(tester, 'explore_rent_unit_millions');

        expect(rentText(tester), '3');
        _expectVisible({'Room A', 'Room B'});
        expect(onSeeResults(tester), isNotNull);
      });
    });

    testWidgets('invalid rent with no earlier limit shows every listing', (
      tester,
    ) async {
      await _pumpExplore(tester);
      await _selectUnit(tester, 'explore_rent_unit_millions');

      await _enterMaxRent(tester, '1.2.3');

      expect(find.textContaining('Enter millions'), findsOneWidget);
      _expectVisible({'Room A', 'Room B', 'Room C', 'Room D'});
    });
  });
}
