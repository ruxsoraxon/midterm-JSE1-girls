import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import 'package:real_landlords_for_students/data/listing_repository.dart';
import 'package:real_landlords_for_students/data/listing_sort.dart';
import 'package:real_landlords_for_students/explore/explore_providers.dart';
import 'package:real_landlords_for_students/formatters.dart';
import 'package:real_landlords_for_students/map_results/map_providers.dart';
import 'package:real_landlords_for_students/map_results/map_results_screen.dart';
import 'package:real_landlords_for_students/models/listing.dart';
import 'package:real_landlords_for_students/search_results/search_results_providers.dart';

import 'support/search_test_fixtures.dart';

final _transparentPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

/// Tiles that load at once from memory, so no test touches the network.
class _FakeTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_transparentPng);
}

/// Tiles that always fail (flutter_test answers every HTTP request with 400).
class _FailingTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      NetworkImage(
        'https://tiles.invalid/${coordinates.z}/${coordinates.x}/'
        '${coordinates.y}.png',
      );
}

GoRouter _router() => GoRouter(
  initialLocation: '/explore/map',
  routes: [
    GoRoute(
      path: '/explore/map',
      name: 'map-results',
      builder: (context, state) => const MapResultsScreen(),
    ),
    GoRoute(
      path: '/listings/:id',
      name: 'listing-details',
      builder: (context, state) =>
          Scaffold(body: Text('Details for ${state.pathParameters['id']}')),
    ),
    stubRoute('/explore/filters', 'filters', 'Filters screen'),
    stubRoute('/explore/results', 'search-results', 'Results screen'),
  ],
);

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  TileProvider? tiles,
  MapTileConfig config = const MapTileConfig(apiKey: 'test-key'),
  List<Override> overrides = const [],
  void Function(ProviderContainer container)? setUp,
}) => pumpRouterApp(
  tester,
  _router(),
  settle: false,
  overrides: [
    mapTileConfigProvider.overrideWithValue(config),
    mapTileProviderFactoryProvider.overrideWithValue(
      () => tiles ?? _FakeTileProvider(),
    ),
    ...overrides,
  ],
  setUp: setUp,
);

/// The camera of the map, read from a layer inside it.
MapCamera _camera(WidgetTester tester) =>
    MapCamera.of(tester.element(find.byType(MarkerLayer)));

String _text(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

void _expectNear(LatLng actual, double latitude, double longitude) {
  expect(actual.latitude, closeTo(latitude, 0.0005));
  expect(actual.longitude, closeTo(longitude, 0.0005));
}

void main() {
  group('markers', () {
    testWidgets('show the located listings and leave out the others', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('map_marker_near')), findsOneWidget);
      expect(find.byKey(const Key('map_marker_mid')), findsOneWidget);
      expect(find.byKey(const Key('map_marker_far')), findsOneWidget);
      // No coordinates, so no marker, and the card says so.
      expect(find.byKey(const Key('map_marker_none')), findsNothing);
      expect(
        _text(tester, 'map_summary'),
        '3 of 4 on the map · 1 without a location',
      );
    });

    testWidgets('tapping a marker opens that listing\'s details', (
      tester,
    ) async {
      await _pump(tester);

      await tapKey(tester, 'map_marker_mid', settle: false);

      expect(find.text('Details for mid'), findsOneWidget);
    });

    for (final campus in [null, testCampusA]) {
      final name = campus == null ? 'no campus' : 'with a distance label';
      testWidgets('the pin tip is on the listing\'s coordinates, $name', (
        tester,
      ) async {
        await _pump(
          tester,
          setUp: (container) {
            if (campus == null) return;
            container.read(selectedCampusProvider.notifier).select(campus);
          },
        );

        final camera = _camera(tester);
        final point =
            tester.getTopLeft(find.byKey(const Key('results_map'))) +
            camera.latLngToScreenOffset(const LatLng(41.3200, 69.2929));
        final icon = tester.getRect(
          find.descendant(
            of: find.byKey(const Key('map_marker_near')),
            matching: find.byIcon(Icons.location_on),
          ),
        );
        // The icon is drawn on a 24-unit grid and its tip is at 22.
        final tip = icon.topCenter + Offset(0, icon.height * 22 / 24);

        expect(tip.dx, closeTo(point.dx, 0.5));
        expect(tip.dy, closeTo(point.dy, 0.5));
      });
    }

    testWidgets('the empty part of a marker box takes no taps', (tester) async {
      await _pump(tester);

      // Without a campus there is no distance label, so the top corner of the
      // box is empty. A pin of another listing could be under it.
      final box = tester.getRect(find.byKey(const Key('map_marker_mid')));
      await tester.tapAt(box.topLeft + const Offset(4, 4));
      await pumpSettled(tester, settle: false);

      expect(find.text('Details for mid'), findsNothing);
      expect(find.byKey(const Key('results_map')), findsOneWidget);
    });

    testWidgets('all located listings fit on a phone screen', (tester) async {
      await _pump(tester);
      tester.view.physicalSize = const Size(360, 700);
      await pumpSettled(tester, settle: false);

      // Open the map again at this size.
      GoRouter.of(tester.element(find.byType(MapResultsScreen)))
          .go('/explore/filters');
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.text('Filters screen')))
          .go('/explore/map');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final screen = Offset.zero & const Size(360, 700);
      for (final id in ['near', 'mid', 'far']) {
        final pin = tester.getRect(find.byKey(Key('map_marker_$id')));
        expect(screen.contains(pin.bottomCenter), isTrue, reason: id);
      }
    });

    testWidgets('follow the Explore search and filters', (tester) async {
      await _pump(
        tester,
        setUp: (container) {
          container
              .read(exploreAudienceProvider.notifier)
              .select(ListingAudience.girls);
        },
      );

      expect(find.byKey(const Key('map_marker_near')), findsOneWidget);
      expect(find.byKey(const Key('map_marker_mid')), findsOneWidget);
      expect(find.byKey(const Key('map_marker_far')), findsNothing);
      expect(_text(tester, 'map_summary'), '2 of 2 on the map');
    });

    testWidgets('show no distance and no campus marker without a campus', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('map_distance_near')), findsNothing);
      expect(find.byKey(const Key('map_campus_marker')), findsNothing);
      expect(find.byKey(const Key('map_campus_label')), findsNothing);
    });
  });

  group('with a campus selected', () {
    testWidgets('centres the map on the campus and marks it', (tester) async {
      await _pump(
        tester,
        setUp: (container) =>
            container.read(selectedCampusProvider.notifier).select(testCampusA),
      );

      _expectNear(_camera(tester).center, 41.3160596, 69.2928968);
      expect(find.byKey(const Key('map_campus_marker')), findsOneWidget);
      expect(
        _text(tester, 'map_campus_label'),
        'Distances from Campus A University',
      );
    });

    testWidgets('shows the distance to each located listing', (tester) async {
      final container = await _pump(
        tester,
        setUp: (container) =>
            container.read(selectedCampusProvider.notifier).select(testCampusA),
      );

      // The map is zoomed in on the campus, so only the listings close to it
      // are on screen. Those show their distance on the marker.
      expect(_text(tester, 'map_distance_near'), '≈ 440 m');
      expect(_text(tester, 'map_distance_mid'), '≈ 2.4 km');
      expect(find.byKey(const Key('map_distance_none')), findsNothing);
      // The far listing is off screen, but its distance is in the same
      // results the markers are built from.
      final results = container.read(searchResultsProvider).value!;
      final far = results.firstWhere((r) => r.listing.id == 'far');
      expect(formatDistanceKm(far.distanceKm!), '≈ 11.2 km');
    });

    testWidgets('changing the campus moves the map and refreshes distances', (
      tester,
    ) async {
      final container = await _pump(
        tester,
        setUp: (container) =>
            container.read(selectedCampusProvider.notifier).select(testCampusA),
      );
      _expectNear(_camera(tester).center, 41.3160596, 69.2928968);

      container.read(selectedCampusProvider.notifier).select(testCampusB);
      await pumpSettled(tester, settle: false);

      _expectNear(_camera(tester).center, 41.3284784, 69.4257205);
      // Campus B is far east, so now the far listing is the one on screen.
      expect(_text(tester, 'map_distance_far'), '< 10 m');
      expect(
        _text(tester, 'map_campus_label'),
        'Distances from Campus B University',
      );
      // The other listings are off screen; their distances were refreshed too.
      final results = container.read(searchResultsProvider).value!;
      final distances = {
        for (final r in results)
          r.listing.id: formatDistanceKm(r.distanceKm ?? -1),
      };
      expect(distances['mid'], '≈ 8.9 km');
      expect(distances['near'], '≈ 11.1 km');
    });

    testWidgets('a campus chosen on the Filters route moves the map', (
      tester,
    ) async {
      final container = await _pump(
        tester,
        setUp: (container) =>
            container.read(selectedCampusProvider.notifier).select(testCampusA),
      );
      await tapKey(tester, 'map_filters_button', settle: false);

      // The map is hidden under Filters while the campus changes.
      container.read(selectedCampusProvider.notifier).select(testCampusB);
      await pumpSettled(tester, settle: false);
      Navigator.of(tester.element(find.text('Filters screen'))).pop();
      await pumpSettled(tester, settle: false);
      await pumpSettled(tester, settle: false);

      _expectNear(_camera(tester).center, 41.3284784, 69.4257205);
      expect(_text(tester, 'map_distance_far'), '< 10 m');
    });

    testWidgets('removing the campus removes the distances', (tester) async {
      final container = await _pump(
        tester,
        setUp: (container) =>
            container.read(selectedCampusProvider.notifier).select(testCampusA),
      );

      container.read(selectedCampusProvider.notifier).clear();
      await pumpSettled(tester, settle: false);

      expect(find.byKey(const Key('map_distance_near')), findsNothing);
      expect(find.byKey(const Key('map_campus_marker')), findsNothing);
    });

    testWidgets('uses the same distances as the results list', (tester) async {
      final container = await _pump(
        tester,
        setUp: (container) =>
            container.read(selectedCampusProvider.notifier).select(testCampusA),
      );

      final results = container.read(searchResultsProvider).value!;
      final nearest = results.firstWhere((r) => r.listing.id == 'near');
      expect(nearest.distanceKm, closeTo(0.44, 0.02));
      expect(_text(tester, 'map_distance_near'), '≈ 440 m');
    });
  });

  group('missing coordinates and empty results', () {
    testWidgets('a result with no located listing shows no markers', (
      tester,
    ) async {
      await _pump(
        tester,
        setUp: (container) =>
            container.read(exploreQueryProvider.notifier).setQuery('yunusobod'),
      );

      expect(find.byKey(const Key('map_marker_none')), findsNothing);
      expect(
        _text(tester, 'map_summary'),
        '0 of 1 on the map · 1 without a location',
      );
      expect(find.byKey(const Key('results_map')), findsOneWidget);
    });

    testWidgets('an empty result shows a message and does not crash', (
      tester,
    ) async {
      await _pump(
        tester,
        setUp: (container) =>
            container.read(exploreQueryProvider.notifier).setQuery('zzz'),
      );

      expect(find.byKey(const Key('map_empty')), findsOneWidget);
      expect(find.text('No listings match your search.'), findsOneWidget);
      expect(find.byKey(const Key('map_summary')), findsNothing);
      expect(find.byKey(const Key('map_marker_near')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the empty message offers the Filters route', (tester) async {
      await _pump(
        tester,
        setUp: (container) =>
            container.read(exploreQueryProvider.notifier).setQuery('zzz'),
      );

      await tapKey(tester, 'map_empty_filters_button', settle: false);

      expect(find.text('Filters screen'), findsOneWidget);
    });

    testWidgets('a campus with an empty result still centres the map', (
      tester,
    ) async {
      await _pump(
        tester,
        setUp: (container) {
          container.read(exploreQueryProvider.notifier).setQuery('zzz');
          container.read(selectedCampusProvider.notifier).select(testCampusB);
        },
      );

      _expectNear(_camera(tester).center, 41.3284784, 69.4257205);
      expect(find.byKey(const Key('map_empty')), findsOneWidget);
      expect(find.byKey(const Key('map_campus_label')), findsNothing);
    });
  });

  group('loading and errors', () {
    testWidgets('shows a loading message that is not an empty result', (
      tester,
    ) async {
      final never = Completer<List<Listing>>();
      await _pump(
        tester,
        overrides: [loadListingsProvider.overrideWith((ref) => never.future)],
      );

      expect(find.byKey(const Key('map_loading')), findsOneWidget);
      expect(find.byKey(const Key('map_empty')), findsNothing);
      expect(find.byKey(const Key('results_map')), findsOneWidget);
    });

    testWidgets('shows a retryable error that is not an empty result', (
      tester,
    ) async {
      var calls = 0;
      await _pump(
        tester,
        overrides: [
          loadListingsProvider.overrideWith((ref) async {
            calls++;
            if (calls == 1) throw StateError('offline');
            return testListings;
          }),
        ],
      );

      expect(find.byKey(const Key('map_error')), findsOneWidget);
      expect(find.byKey(const Key('map_empty')), findsNothing);

      await tapKey(tester, 'map_retry_button', settle: false);

      expect(find.byKey(const Key('map_error')), findsNothing);
      expect(find.byKey(const Key('map_marker_near')), findsOneWidget);
      expect(calls, 2);
    });
  });

  group('map tiles and attribution', () {
    const attribution =
        '© Stadia Maps © OpenMapTiles © OpenStreetMap contributors';

    testWidgets('keeps the attribution visible', (tester) async {
      await _pump(tester);

      expect(mapAttributionText, attribution);
      expect(find.text(attribution), findsOneWidget);
      expect(find.byType(TileLayer), findsOneWidget);
    });

    testWidgets('keeps the attribution visible when tiles fail', (
      tester,
    ) async {
      // flutter_map prints one line for every failed tile. They all fail here
      // on purpose, so keep those lines out of the test output.
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {};
      try {
        await _pump(tester, tiles: _FailingTileProvider());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await pumpSettled(tester, settle: false);
      } finally {
        debugPrint = originalDebugPrint;
      }

      expect(find.text(attribution), findsOneWidget);
      expect(find.byKey(const Key('map_marker_near')), findsOneWidget);
    });

    testWidgets('keeps the attribution visible without an API key', (
      tester,
    ) async {
      await _pump(tester, config: const MapTileConfig());

      expect(find.text(attribution), findsOneWidget);
      expect(find.byType(TileLayer), findsNothing);
      expect(find.byKey(const Key('map_key_missing')), findsOneWidget);
      // The listings can still be used without tiles.
      expect(find.byKey(const Key('map_marker_near')), findsOneWidget);
    });

    testWidgets('loads tiles without a key on a local web page', (
      tester,
    ) async {
      await _pump(tester, config: const MapTileConfig(isLocalWeb: true));

      expect(find.byType(TileLayer), findsOneWidget);
      expect(find.byKey(const Key('map_key_missing')), findsNothing);
      expect(find.text(attribution), findsOneWidget);
    });

    testWidgets('does not mention the missing key when one is set', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('map_key_missing')), findsNothing);
    });
  });

  group('tile configuration', () {
    test('uses the Stadia Alidade Smooth raster tiles with the key', () {
      const config = MapTileConfig(apiKey: 'abc123');

      expect(
        config.urlTemplate,
        'https://tiles.stadiamaps.com/tiles/alidade_smooth/'
        '{z}/{x}/{y}{r}.png?api_key=abc123',
      );
      expect(config.hasApiKey, isTrue);
      expect(const MapTileConfig().hasApiKey, isFalse);
    });

    test('leaves the key out of the URL on a local web page', () {
      const local = MapTileConfig(isLocalWeb: true);
      expect(local.canLoadTiles, isTrue);
      expect(local.urlTemplate, isNot(contains('api_key')));

      // A key is still used when there is one.
      const withKey = MapTileConfig(apiKey: 'abc', isLocalWeb: true);
      expect(withKey.urlTemplate, endsWith('?api_key=abc'));
    });

    test('only localhost in a browser counts as a local web page', () {
      bool isLocal(String url, {bool isWeb = true}) =>
          MapTileConfig.isLocalWebPage(Uri.parse(url), isWeb: isWeb);

      expect(isLocal('http://localhost:5173/#/explore/map'), isTrue);
      expect(isLocal('http://127.0.0.1:8080/'), isTrue);
      expect(isLocal('https://rooms.example.uz/'), isFalse);
      expect(isLocal('https://localhost.example.uz/'), isFalse);
      // Mobile and desktop always need a key.
      expect(isLocal('http://localhost:5173/', isWeb: false), isFalse);
      expect(isLocal('file:///', isWeb: false), isFalse);
    });

    test('every map gets its own tile loader', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final create = container.read(mapTileProviderFactoryProvider);
      final first = create();
      final second = create();
      addTearDown(first.dispose);
      addTearDown(second.dispose);

      // Closing a map disposes its loader, so the next map needs a new one.
      expect(identical(first, second), isFalse);
    });

    test('has no key unless one is passed with --dart-define', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(mapTileConfigProvider).hasApiKey, isFalse);
    });
  });

  group('navigation', () {
    testWidgets('List opens the results when the map was opened directly', (
      tester,
    ) async {
      await _pump(tester);

      await tapKey(tester, 'results_view_list', settle: false);

      expect(find.text('Results screen'), findsOneWidget);
    });

    testWidgets('the Filters button opens the Filters route', (tester) async {
      await _pump(tester);

      await tapKey(tester, 'map_filters_button', settle: false);

      expect(find.text('Filters screen'), findsOneWidget);
    });

    testWidgets('keeps the sort chosen on the results screen', (tester) async {
      final container = await _pump(
        tester,
        setUp: (container) => container
            .read(searchSortProvider.notifier)
            .select(ListingSort.rentLowToHigh),
      );

      expect(container.read(searchSortProvider), ListingSort.rentLowToHigh);
      expect(find.byKey(const Key('map_marker_near')), findsOneWidget);
    });
  });
}
