import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:real_landlords_for_students/data/listing_repository.dart';
import 'package:real_landlords_for_students/data/listing_sort.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';
import 'package:real_landlords_for_students/explore/explore_providers.dart';
import 'package:real_landlords_for_students/explore/explore_screen.dart';
import 'package:real_landlords_for_students/models/listing.dart';
import 'package:real_landlords_for_students/search_results/results_view_toggle.dart';
import 'package:real_landlords_for_students/search_results/search_results_providers.dart';
import 'package:real_landlords_for_students/search_results/search_results_screen.dart';
import 'package:real_landlords_for_students/search_results/sort_results_screen.dart';

Listing _listing(
  String id, {
  required String title,
  required int rent,
  required DateTime createdAt,
  String district = 'Chilonzor',
  ListingAudience audience = ListingAudience.studentsWelcome,
  double? latitude,
  double? longitude,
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
    createdAt: createdAt,
    latitude: latitude,
    longitude: longitude,
    forWhom: audience,
  );
}

const _campusA = UniversityCampus(
  id: 'campus_a',
  universityId: 'university_a',
  universityName: 'Campus A University',
  name: 'Campus A University',
  address: 'Tashkent',
  latitude: 41.3160596,
  longitude: 69.2928968,
);

const _campusB = UniversityCampus(
  id: 'campus_b',
  universityId: 'university_b',
  universityName: 'Campus B University',
  name: 'Campus B University',
  address: 'Tashkent',
  latitude: 41.3284784,
  longitude: 69.4257205,
);

// From campus A: near ≈ 440 m, mid ≈ 2.4 km, far ≈ 11.2 km.
// From campus B: far < 10 m, mid ≈ 8.9 km, near ≈ 11.1 km.
final _testListings = [
  _listing(
    'near',
    title: 'Room Near',
    rent: 3000000,
    createdAt: DateTime(2026, 10, 10),
    audience: ListingAudience.girls,
    latitude: 41.3200,
    longitude: 69.2929,
  ),
  _listing(
    'mid',
    title: 'Room Mid',
    rent: 2000000,
    createdAt: DateTime(2026, 10, 20),
    audience: ListingAudience.girls,
    latitude: 41.3246,
    longitude: 69.3191,
  ),
  _listing(
    'far',
    title: 'Room Far',
    rent: 4000000,
    createdAt: DateTime(2026, 10, 30),
    audience: ListingAudience.boys,
    latitude: 41.3285,
    longitude: 69.4257,
  ),
  _listing(
    'none',
    title: 'Room NoGps',
    rent: 1000000,
    createdAt: DateTime(2026, 11, 5),
    district: 'Yunusobod',
  ),
];

const _allTitles = ['Room Near', 'Room Mid', 'Room Far', 'Room NoGps'];

GoRouter _testRouter({String initialLocation = '/explore/results'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/explore',
        name: 'explore',
        builder: (context, state) => const ExploreScreen(),
      ),
      GoRoute(
        path: '/explore/results',
        name: 'search-results',
        builder: (context, state) => const SearchResultsScreen(),
      ),
      GoRoute(
        path: '/explore/results/sort',
        name: 'sort-results',
        builder: (context, state) => const SortResultsScreen(),
      ),
      GoRoute(
        path: '/explore/map',
        name: 'map-results',
        builder: (context, state) => const Scaffold(
          body: Column(
            children: [
              ResultsViewToggle(selected: ResultsView.map),
              Text('Map screen'),
            ],
          ),
        ),
      ),
      GoRoute(
        path: '/listings/:id',
        name: 'listing-details',
        builder: (context, state) =>
            Scaffold(body: Text('Details for ${state.pathParameters['id']}')),
      ),
    ],
  );
}

ListingRepository _repository([List<Listing>? listings]) => ListingRepository(
  landlords: const [],
  listings: listings ?? _testListings,
  campuses: const [_campusB, _campusA],
);

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<Override> overrides = const [],
  String initialLocation = '/explore/results',
  void Function(ProviderContainer container)? setUp,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer(
    overrides: [
      listingRepositoryProvider.overrideWithValue(_repository()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  setUp?.call(container);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerConfig: _testRouter(initialLocation: initialLocation),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// The room titles that are on screen, from top to bottom.
List<String> _titlesInOrder(WidgetTester tester) {
  final shown = [
    for (final title in _allTitles)
      if (find.text(title).evaluate().isNotEmpty) title,
  ];
  shown.sort(
    (a, b) => tester
        .getTopLeft(find.text(a))
        .dy
        .compareTo(tester.getTopLeft(find.text(b)).dy),
  );
  return shown;
}

Future<void> _openSortScreen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('results_sort_button')));
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

ListTile _tile(WidgetTester tester, String key) => tester.widget<ListTile>(
  find.descendant(of: find.byKey(Key(key)), matching: find.byType(ListTile)),
);

bool _isSelected(WidgetTester tester, String key) =>
    _tile(tester, key).selected;

/// The text field inside the campus dropdown.
Finder _campusField() => find.descendant(
  of: find.byKey(const Key('campus_menu')),
  matching: find.byType(TextField),
);

/// What the campus dropdown currently shows.
String _campusText(WidgetTester tester) =>
    tester.widget<TextField>(_campusField()).controller!.text;

Future<void> _openCampusMenu(WidgetTester tester) async {
  await tester.tap(_campusField());
  await tester.pumpAndSettle();
}

/// Opens the campus dropdown and picks the entry with [label].
Future<void> _chooseCampus(WidgetTester tester, String label) async {
  await _openCampusMenu(tester);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  group('search and filters', () {
    testWidgets('shows everything when no search or filter is active', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('results_no_criteria')), findsOneWidget);
      expect(_titlesInOrder(tester), hasLength(4));
    });

    testWidgets('reflects the active query and filters', (tester) async {
      await _pump(
        tester,
        setUp: (container) {
          container.read(exploreQueryProvider.notifier).setQuery('chilonzor');
          container.read(exploreMaxRentProvider.notifier).setMaxRent(3500000);
          container
              .read(exploreAudienceProvider.notifier)
              .select(ListingAudience.girls);
        },
      );

      expect(find.text('"chilonzor"'), findsOneWidget);
      expect(find.text('Up to 3 500 000 UZS / month'), findsOneWidget);
      expect(find.text('Girls'), findsOneWidget);
      expect(find.byKey(const Key('results_no_criteria')), findsNothing);
      // Only the girls rooms in Chilonzor up to 3.5M: Near and Mid.
      expect(_titlesInOrder(tester), ['Room Mid', 'Room Near']);
    });
  });

  group('sorting', () {
    testWidgets('defaults to newest first', (tester) async {
      await _pump(tester);

      expect(find.text('Sorted by Newest first'), findsOneWidget);
      expect(_titlesInOrder(tester), [
        'Room NoGps',
        'Room Far',
        'Room Mid',
        'Room Near',
      ]);
    });

    testWidgets('sorts by monthly rent, and keeps the choice', (tester) async {
      final container = await _pump(tester);

      await _openSortScreen(tester);
      await _tapKey(tester, 'sort_option_rentLowToHigh');
      await _tapKey(tester, 'sort_done_button');

      expect(find.text('Sorted by Rent: low to high'), findsOneWidget);
      expect(_titlesInOrder(tester), [
        'Room NoGps',
        'Room Mid',
        'Room Near',
        'Room Far',
      ]);
      expect(container.read(searchSortProvider), ListingSort.rentLowToHigh);

      await _openSortScreen(tester);
      expect(_isSelected(tester, 'sort_option_rentLowToHigh'), isTrue);
      expect(_isSelected(tester, 'sort_option_newest'), isFalse);
    });

    testWidgets('sorts by rent from high to low', (tester) async {
      await _pump(tester);

      await _openSortScreen(tester);
      await _tapKey(tester, 'sort_option_rentHighToLow');
      await _tapKey(tester, 'sort_done_button');

      expect(find.text('Sorted by Rent: high to low'), findsOneWidget);
      expect(_titlesInOrder(tester), [
        'Room Far',
        'Room Near',
        'Room Mid',
        'Room NoGps',
      ]);
    });

    testWidgets('offers the four sorts', (tester) async {
      await _pump(tester);
      await _openSortScreen(tester);

      for (final label in [
        'Newest first',
        'Rent: low to high',
        'Rent: high to low',
        'Nearest first',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('the Sort button is in the app bar and says Sort', (
      tester,
    ) async {
      await _pump(tester);

      final button = find.descendant(
        of: find.byType(AppBar),
        matching: find.byKey(const Key('results_sort_button')),
      );
      expect(button, findsOneWidget);
      expect(
        find.descendant(of: button, matching: find.text('Sort')),
        findsOneWidget,
      );
      expect(find.text('Sort & campus'), findsNothing);
    });

    testWidgets('can go back to newest first', (tester) async {
      await _pump(tester);

      await _openSortScreen(tester);
      await _tapKey(tester, 'sort_option_rentLowToHigh');
      await _tapKey(tester, 'sort_option_newest');
      await _tapKey(tester, 'sort_done_button');

      expect(find.text('Sorted by Newest first'), findsOneWidget);
      expect(_titlesInOrder(tester).first, 'Room NoGps');
    });
  });

  group('campus distance', () {
    testWidgets('shows no distances until a campus is selected', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('listing_distance_near')), findsNothing);
      expect(find.byKey(const Key('results_campus_label')), findsNothing);
    });

    testWidgets('nearest first is disabled until a campus is chosen', (
      tester,
    ) async {
      await _pump(tester);
      await _openSortScreen(tester);

      expect(_tile(tester, 'sort_option_nearest').enabled, isFalse);
      expect(find.text('Choose a campus below to use this'), findsOneWidget);

      await _tapKey(tester, 'sort_option_nearest');
      expect(_isSelected(tester, 'sort_option_nearest'), isFalse);
      expect(_isSelected(tester, 'sort_option_newest'), isTrue);
    });

    testWidgets('lists the supported campuses', (tester) async {
      await _pump(tester);
      await _openSortScreen(tester);

      expect(_campusText(tester), isEmpty);

      await _openCampusMenu(tester);
      expect(find.text('Campus A University'), findsOneWidget);
      expect(find.text('Campus B University'), findsOneWidget);
    });

    testWidgets('shows the distance to each located listing', (tester) async {
      await _pump(tester);

      await _openSortScreen(tester);
      await _chooseCampus(tester, 'Campus A University');
      await _tapKey(tester, 'sort_done_button');

      expect(find.text('Distance from Campus A University'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('listing_distance_near')))
            .data,
        '≈ 440 m',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('listing_distance_mid'))).data,
        '≈ 2.4 km',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('listing_distance_far'))).data,
        '≈ 11.2 km',
      );
    });

    testWidgets('writes the campus name in bold', (tester) async {
      await _pump(
        tester,
        setUp: (container) =>
            container.read(selectedCampusProvider.notifier).select(_campusA),
      );

      final label = tester.widget<Text>(
        find.byKey(const Key('results_campus_label')),
      );
      final span = label.textSpan! as TextSpan;
      expect(span.toPlainText(), 'Distance from Campus A University');
      final name = span.children!.single as TextSpan;
      expect(name.text, 'Campus A University');
      expect(name.style?.fontWeight, FontWeight.bold);
      expect(name.style?.fontStyle, isNot(FontStyle.italic));
      expect(
        label.style,
        tester.widget<Text>(find.byKey(const Key('results_sort_label'))).style,
      );
    });

    testWidgets('sorts nearest first with unlocated listings last', (
      tester,
    ) async {
      await _pump(tester);

      await _openSortScreen(tester);
      await _chooseCampus(tester, 'Campus A University');
      await _tapKey(tester, 'sort_option_nearest');
      await _tapKey(tester, 'sort_done_button');

      expect(find.text('Sorted by Nearest first'), findsOneWidget);
      expect(find.byKey(const Key('results_unlocated_note')), findsOneWidget);
      expect(_titlesInOrder(tester), [
        'Room Near',
        'Room Mid',
        'Room Far',
        'Room NoGps',
      ]);
    });

    testWidgets('changing the campus updates distances and order', (
      tester,
    ) async {
      final container = await _pump(tester);

      await _openSortScreen(tester);
      await _chooseCampus(tester, 'Campus A University');
      await _tapKey(tester, 'sort_option_nearest');
      await _chooseCampus(tester, 'Campus B University');
      await _tapKey(tester, 'sort_done_button');

      expect(find.text('Distance from Campus B University'), findsOneWidget);
      expect(_titlesInOrder(tester), [
        'Room Far',
        'Room Mid',
        'Room Near',
        'Room NoGps',
      ]);
      expect(
        tester.widget<Text>(find.byKey(const Key('listing_distance_far'))).data,
        '< 10 m',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('listing_distance_mid'))).data,
        '≈ 8.9 km',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('listing_distance_near')))
            .data,
        '≈ 11.1 km',
      );
      expect(container.read(selectedCampusProvider)?.id, 'campus_b');
    });

    testWidgets('keeps the selected campus when returning to results', (
      tester,
    ) async {
      await _pump(tester);

      await _openSortScreen(tester);
      await _chooseCampus(tester, 'Campus B University');
      await _tapKey(tester, 'sort_done_button');
      await _openSortScreen(tester);

      expect(_campusText(tester), 'Campus B University');
    });

    testWidgets('clearing the campus removes distances and nearest sort', (
      tester,
    ) async {
      final container = await _pump(tester);

      await _openSortScreen(tester);
      await _chooseCampus(tester, 'Campus A University');
      await _tapKey(tester, 'sort_option_nearest');
      await _chooseCampus(tester, 'No campus');
      await _tapKey(tester, 'sort_done_button');

      expect(find.text('Sorted by Newest first'), findsOneWidget);
      expect(find.byKey(const Key('listing_distance_near')), findsNothing);
      expect(container.read(selectedCampusProvider), isNull);
      expect(container.read(searchSortProvider), ListingSort.newest);
    });
  });

  group('campus list', () {
    final catalog = [
      for (final entry in {
        'campus_law': 'Tashkent State University of Law',
        'campus_cau': 'Central Asian University in Tashkent',
        'campus_nuu': 'New Uzbekistan University',
      }.entries)
        UniversityCampus(
          id: entry.key,
          universityId: 'u_${entry.key}',
          universityName: entry.value,
          name: entry.value,
          address: 'Tashkent',
          latitude: 41.3,
          longitude: 69.2,
        ),
    ];

    Future<ProviderContainer> pumpCatalog(WidgetTester tester) async {
      final container = await _pump(
        tester,
        overrides: [loadCampusesProvider.overrideWith((ref) => catalog)],
      );
      await _openSortScreen(tester);
      return container;
    }

    testWidgets('is one dropdown, not a button for every campus', (
      tester,
    ) async {
      await pumpCatalog(tester);

      expect(find.byType(DropdownMenu<String>), findsOneWidget);
      // Closed: none of the campuses is shown yet.
      expect(find.text('New Uzbekistan University'), findsNothing);

      await _openCampusMenu(tester);
      expect(find.text('New Uzbekistan University'), findsOneWidget);
      expect(find.text('No campus'), findsWidgets);
    });

    testWidgets('starts empty so a campus name can be typed at once', (
      tester,
    ) async {
      await pumpCatalog(tester);
      expect(_campusText(tester), isEmpty);

      await tester.enterText(_campusField(), 'new');
      await tester.pumpAndSettle();

      expect(_campusText(tester), 'new');
      expect(find.text('New Uzbekistan University'), findsOneWidget);
      expect(find.text('Tashkent State University of Law'), findsNothing);
    });

    testWidgets('is empty again after choosing No campus', (tester) async {
      await pumpCatalog(tester);

      await _chooseCampus(tester, 'New Uzbekistan University');
      expect(_campusText(tester), 'New Uzbekistan University');

      await _chooseCampus(tester, 'No campus');
      expect(_campusText(tester), isEmpty);
    });

    testWidgets('is in alphabetical order', (tester) async {
      await _pump(tester);
      await _openSortScreen(tester);
      await _openCampusMenu(tester);

      // The repository holds them as B, A; the menu shows A first.
      final a = tester.getTopLeft(find.text('Campus A University')).dy;
      final b = tester.getTopLeft(find.text('Campus B University')).dy;
      expect(a, lessThan(b));
    });

    testWidgets('can be filtered by typing, ignoring case', (tester) async {
      await pumpCatalog(tester);

      await tester.enterText(_campusField(), 'uNiVeRsItY oF');
      await tester.pumpAndSettle();

      expect(find.text('Tashkent State University of Law'), findsOneWidget);
      expect(find.text('New Uzbekistan University'), findsNothing);
      expect(find.text('Central Asian University in Tashkent'), findsNothing);
    });

    testWidgets('shows every campus again when the text is cleared', (
      tester,
    ) async {
      await pumpCatalog(tester);

      await tester.enterText(_campusField(), 'law');
      await tester.pumpAndSettle();
      expect(find.text('New Uzbekistan University'), findsNothing);

      await tester.enterText(_campusField(), '');
      await tester.pumpAndSettle();
      expect(find.text('New Uzbekistan University'), findsOneWidget);
      expect(find.text('Central Asian University in Tashkent'), findsOneWidget);
    });

    testWidgets('keeps No campus available when nothing matches', (
      tester,
    ) async {
      await pumpCatalog(tester);

      await tester.enterText(_campusField(), 'zzz');
      await tester.pumpAndSettle();

      expect(find.text('New Uzbekistan University'), findsNothing);
      expect(find.text('Tashkent State University of Law'), findsNothing);
      expect(find.text('No campus'), findsWidgets);
    });

    testWidgets('selects the campus that was picked from the menu', (
      tester,
    ) async {
      final container = await pumpCatalog(tester);

      await _chooseCampus(tester, 'New Uzbekistan University');

      expect(container.read(selectedCampusProvider)?.id, 'campus_nuu');
      expect(_campusText(tester), 'New Uzbekistan University');
    });

    testWidgets('keeps the selected campus while the filter text changes', (
      tester,
    ) async {
      final container = await pumpCatalog(tester);

      await _chooseCampus(tester, 'New Uzbekistan University');
      await tester.enterText(_campusField(), 'law');
      await tester.pumpAndSettle();

      expect(container.read(selectedCampusProvider)?.id, 'campus_nuu');
    });
  });

  group('listings without coordinates', () {
    testWidgets('stay in ordinary search and show no distance', (tester) async {
      await _pump(
        tester,
        setUp: (container) {
          container.read(exploreQueryProvider.notifier).setQuery('yunusobod');
          container.read(selectedCampusProvider.notifier).select(_campusA);
        },
      );

      expect(find.text('Room NoGps'), findsOneWidget);
      expect(find.byKey(const Key('listing_distance_none')), findsNothing);
    });

    testWidgets('are listed after located ones in a distance sort', (
      tester,
    ) async {
      await _pump(
        tester,
        setUp: (container) {
          container.read(selectedCampusProvider.notifier).select(_campusA);
          container
              .read(searchSortProvider.notifier)
              .select(ListingSort.nearest);
        },
      );

      expect(_titlesInOrder(tester).last, 'Room NoGps');
      expect(find.byKey(const Key('listing_distance_none')), findsNothing);
      expect(find.byKey(const Key('listing_distance_near')), findsOneWidget);
    });
  });

  group('navigation', () {
    testWidgets('selecting a result opens its details with the right ID', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.text('Room Mid'));
      await tester.pumpAndSettle();

      expect(find.text('Details for mid'), findsOneWidget);
    });

    testWidgets('List and Map switch between the two views', (tester) async {
      await _pump(tester);
      expect(find.text('List'), findsOneWidget);
      expect(find.text('Map'), findsOneWidget);

      await _tapKey(tester, 'results_view_map');
      expect(find.text('Map screen'), findsOneWidget);

      await _tapKey(tester, 'results_view_list');
      expect(find.text('Map screen'), findsNothing);
      expect(find.text('Search results'), findsOneWidget);
    });

    testWidgets('opens the results from Explore', (tester) async {
      await _pump(tester, initialLocation: '/explore');
      expect(find.text('See results'), findsOneWidget);

      await tester.tap(find.byKey(const Key('explore_see_results_button')));
      await tester.pumpAndSettle();

      expect(find.text('Search results'), findsOneWidget);
      expect(find.byKey(const Key('results_sort_button')), findsOneWidget);
    });

    testWidgets('keyboard search waits for a valid rent on Explore', (
      tester,
    ) async {
      await _pump(tester, initialLocation: '/explore');
      final rentField = find.byKey(const Key('explore_max_rent_field'));
      final searchField = find.byKey(const Key('explore_search_field'));

      await tester.enterText(rentField, '0');
      await tester.pump();
      await tester.showKeyboard(searchField);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Search results'), findsNothing);

      await tester.enterText(rentField, '3000000');
      await tester.pump();
      await tester.showKeyboard(searchField);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Search results'), findsOneWidget);
    });

    testWidgets('shows the Explore search and filters on the results', (
      tester,
    ) async {
      await _pump(tester, initialLocation: '/explore');

      await tester.enterText(
        find.byKey(const Key('explore_search_field')),
        'yunusobod',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('explore_see_results_button')));
      await tester.pumpAndSettle();

      expect(find.text('"yunusobod"'), findsOneWidget);
      expect(_titlesInOrder(tester), ['Room NoGps']);
    });
  });

  group('empty, loading and error states', () {
    testWidgets('shows an empty state when nothing matches', (tester) async {
      await _pump(
        tester,
        setUp: (container) =>
            container.read(exploreQueryProvider.notifier).setQuery('zzz'),
      );

      expect(find.byKey(const Key('results_empty')), findsOneWidget);
      expect(find.text('No listings match your search'), findsOneWidget);
      expect(find.byKey(const Key('results_error')), findsNothing);
      expect(find.byKey(const Key('results_loading')), findsNothing);
      expect(_titlesInOrder(tester), isEmpty);
    });

    testWidgets('shows a loading state that is not an empty state', (
      tester,
    ) async {
      final never = Completer<List<Listing>>();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: [loadListingsProvider.overrideWith((ref) => never.future)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: _testRouter()),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('results_loading')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byKey(const Key('results_empty')), findsNothing);
      expect(find.text('No listings match your search'), findsNothing);
    });

    testWidgets('shows a retryable error that is not an empty state', (
      tester,
    ) async {
      var calls = 0;
      await _pump(
        tester,
        overrides: [
          loadListingsProvider.overrideWith((ref) async {
            calls++;
            if (calls == 1) throw StateError('offline');
            return _testListings;
          }),
        ],
      );

      expect(find.byKey(const Key('results_error')), findsOneWidget);
      expect(find.text('Could not load listings'), findsOneWidget);
      expect(find.byKey(const Key('results_empty')), findsNothing);
      expect(find.text('No listings match your search'), findsNothing);

      await _tapKey(tester, 'results_retry_button');

      expect(find.byKey(const Key('results_error')), findsNothing);
      expect(_titlesInOrder(tester), hasLength(4));
      expect(calls, 2);
    });

    testWidgets('the campus list can fail and be retried', (tester) async {
      var calls = 0;
      await _pump(
        tester,
        overrides: [
          loadCampusesProvider.overrideWith((ref) async {
            calls++;
            if (calls == 1) throw StateError('offline');
            return const [_campusA];
          }),
        ],
      );
      await _openSortScreen(tester);

      expect(find.byKey(const Key('campus_error')), findsOneWidget);
      expect(find.text('Could not load campuses.'), findsOneWidget);

      await _tapKey(tester, 'campus_retry_button');

      expect(find.byKey(const Key('campus_error')), findsNothing);
      expect(find.byKey(const Key('campus_menu')), findsOneWidget);

      await _openCampusMenu(tester);
      expect(find.text('Campus A University'), findsOneWidget);
    });
  });
}
