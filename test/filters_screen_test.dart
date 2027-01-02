import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/data/listing_sort.dart';
import 'package:real_landlords_for_students/explore/explore_providers.dart';
import 'package:real_landlords_for_students/models/listing.dart';
import 'package:real_landlords_for_students/search_filters/filters_screen.dart';
import 'package:real_landlords_for_students/search_preferences/saved_search.dart';
import 'package:real_landlords_for_students/search_preferences/saved_search_providers.dart';
import 'package:real_landlords_for_students/search_preferences/saved_search_repository.dart';
import 'package:real_landlords_for_students/search_preferences/search_preferences_screen.dart';
import 'package:real_landlords_for_students/search_results/search_results_providers.dart';
import 'package:real_landlords_for_students/search_results/search_results_screen.dart';

import 'support/search_test_fixtures.dart';

class _StudentSession extends AuthSessionNotifier {
  @override
  AuthSession? build() => const AuthSession(
    userId: 'user-1',
    email: 'student@example.uz',
    role: UserRole.student,
    roleSelected: true,
    accessToken: 'token-1',
  );
}

/// The real Search preferences route, for tests that open a saved search.
final _preferencesRoute = GoRoute(
  path: '/search-preferences',
  name: 'search-preferences',
  builder: (context, state) => const SearchPreferencesScreen(),
);

GoRouter _router({
  String initialLocation = '/explore/results',
  GoRoute? preferencesRoute,
}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/explore/results',
      name: 'search-results',
      builder: (context, state) => const SearchResultsScreen(),
    ),
    GoRoute(
      path: '/explore/filters',
      name: 'filters',
      builder: (context, state) => const FiltersScreen(),
    ),
    stubRoute('/explore/results/sort', 'sort-results', 'Sort screen'),
    stubRoute('/explore/map', 'map-results', 'Map screen'),
    preferencesRoute ??
        stubRoute(
          '/search-preferences',
          'search-preferences',
          'Preferences screen',
        ),
    stubRoute('/listings/:id', 'listing-details', 'Details'),
  ],
);

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  void Function(ProviderContainer container)? setUp,
  String initialLocation = '/explore/results',
}) => pumpRouterApp(
  tester,
  _router(initialLocation: initialLocation),
  setUp: setUp,
);

/// Leaves the screen of type [T] with a back navigation.
Future<void> _leave<T extends Widget>(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(T))).pop();
  await tester.pumpAndSettle();
}

Future<void> _openFilters(WidgetTester tester) =>
    tapKey(tester, 'results_filters_button');

String _text(WidgetTester tester, String key) =>
    tester.widget<TextField>(find.byKey(Key(key))).controller!.text;

VoidCallback? _onApply(WidgetTester tester) => tester
    .widget<FilledButton>(find.byKey(const Key('filters_apply_button')))
    .onPressed;

Future<void> _enterRent(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('rent_limit_field')), text);
  await tester.pump();
}

bool _chipSelected(WidgetTester tester, String key) =>
    tester.widget<ChoiceChip>(find.byKey(Key(key))).selected;

void main() {
  group('Filters route', () {
    testWidgets('opens from the results with the current search state', (
      tester,
    ) async {
      await _pump(
        tester,
        setUp: (container) {
          container.read(exploreQueryProvider.notifier).setQuery('yunusobod');
          container.read(exploreMaxRentProvider.notifier).setMaxRent(3500000);
          container
              .read(exploreAudienceProvider.notifier)
              .select(ListingAudience.girls);
          container.read(selectedCampusProvider.notifier).select(testCampusA);
        },
      );

      await _openFilters(tester);

      expect(find.text('Filters'), findsWidgets);
      expect(_text(tester, 'filters_query_field'), 'yunusobod');
      expect(_text(tester, 'rent_limit_field'), '3500000');
      expect(_chipSelected(tester, 'filters_audience_girls'), isTrue);
      expect(_chipSelected(tester, 'filters_audience_boys'), isFalse);
      expect(campusFieldText(tester), 'Campus A University');
    });

    testWidgets('offers the three audiences and no All choice', (tester) async {
      await _pump(tester);
      await _openFilters(tester);

      expect(find.byType(ChoiceChip), findsNWidgets(3));
      expect(find.text('All'), findsNothing);
    });

    testWidgets('Apply edits the shared state and returns to the results', (
      tester,
    ) async {
      final container = await _pump(
        tester,
        setUp: (container) {
          container
              .read(searchSortProvider.notifier)
              .select(ListingSort.rentLowToHigh);
        },
      );
      await _openFilters(tester);

      await tester.enterText(
        find.byKey(const Key('filters_query_field')),
        'chilonzor',
      );
      await tester.enterText(
        find.byKey(const Key('rent_limit_field')),
        '3500000',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('filters_audience_girls')));
      await tester.pump();
      await tapKey(tester, 'filters_apply_button');

      // Back on the results, using the same providers as Explore.
      expect(find.byKey(const Key('results_filters_button')), findsOneWidget);
      expect(container.read(exploreQueryProvider), 'chilonzor');
      expect(container.read(exploreMaxRentProvider), 3500000);
      expect(container.read(exploreAudienceProvider), ListingAudience.girls);
      expect(find.text('"chilonzor"'), findsOneWidget);
      expect(find.text('Up to 3 500 000 UZS / month'), findsOneWidget);
      expect(find.text('Girls'), findsOneWidget);
      expect(titlesInOrder(tester), ['Room Mid', 'Room Near']);
      // The sort chosen earlier is still in place.
      expect(find.text('Sorted by Rent: low to high'), findsOneWidget);
    });

    testWidgets('Apply can pick the campus and the results show distances', (
      tester,
    ) async {
      final container = await _pump(tester);
      await _openFilters(tester);

      await chooseCampus(tester, 'Campus B University');
      await tapKey(tester, 'filters_apply_button');

      expect(container.read(selectedCampusProvider)?.id, 'campus_b');
      expect(find.text('Distance from Campus B University'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('listing_distance_far'))).data,
        '< 10 m',
      );
    });

    testWidgets('leaving without Apply changes nothing', (tester) async {
      final container = await _pump(tester);
      await _openFilters(tester);

      await tester.enterText(
        find.byKey(const Key('filters_query_field')),
        'zzz',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('filters_audience_boys')));
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(container.read(exploreQueryProvider), isEmpty);
      expect(container.read(exploreAudienceProvider), isNull);
      expect(titlesInOrder(tester), hasLength(4));
    });

    testWidgets(
      'Clear filters drops rent and audience, keeps text and campus',
      (tester) async {
        final container = await _pump(
          tester,
          setUp: (container) {
            container.read(exploreQueryProvider.notifier).setQuery('chilonzor');
            container.read(exploreMaxRentProvider.notifier).setMaxRent(2500000);
            container
                .read(exploreAudienceProvider.notifier)
                .select(ListingAudience.girls);
            container.read(selectedCampusProvider.notifier).select(testCampusA);
          },
        );
        await _openFilters(tester);

        await tapKey(tester, 'filters_clear_button');

        // Back on the results with the state kept except the two filters.
        expect(find.byKey(const Key('results_filters_button')), findsOneWidget);
        expect(container.read(exploreMaxRentProvider), isNull);
        expect(container.read(exploreAudienceProvider), isNull);
        expect(container.read(exploreQueryProvider), 'chilonzor');
        expect(container.read(selectedCampusProvider)?.id, 'campus_a');
        expect(titlesInOrder(tester), ['Room Far', 'Room Mid', 'Room Near']);
      },
    );

    testWidgets('Clear filters is only offered while a filter is set', (
      tester,
    ) async {
      await _pump(tester);
      await _openFilters(tester);
      expect(find.byKey(const Key('filters_clear_button')), findsNothing);

      await tester.tap(find.byKey(const Key('filters_audience_girls')));
      await tester.pump();
      expect(find.byKey(const Key('filters_clear_button')), findsOneWidget);
    });

    testWidgets('choosing No campus removes the campus', (tester) async {
      final container = await _pump(
        tester,
        setUp: (container) {
          container.read(selectedCampusProvider.notifier).select(testCampusA);
          container
              .read(searchSortProvider.notifier)
              .select(ListingSort.nearest);
        },
      );
      await _openFilters(tester);

      await chooseCampus(tester, 'No campus');
      await tapKey(tester, 'filters_apply_button');

      expect(container.read(selectedCampusProvider), isNull);
      expect(container.read(searchSortProvider), ListingSort.newest);
      expect(find.byKey(const Key('results_campus_label')), findsNothing);
    });
  });

  group('an invalid maximum rent', () {
    void setRent(ProviderContainer container) =>
        container.read(exploreMaxRentProvider.notifier).setMaxRent(3500000);

    testWidgets('blocks Apply and keeps the current limit', (tester) async {
      final container = await _pump(tester, setUp: setRent);
      await _openFilters(tester);

      await _enterRent(tester, '0');

      expect(
        find.text('Enter an amount above 0, for example 3500000.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('filters_rent_invalid_note')),
        findsOneWidget,
      );
      expect(_onApply(tester), isNull);

      await tapKey(tester, 'filters_apply_button');
      // Still on the Filters route, and nothing was applied.
      expect(find.byKey(const Key('filters_apply_button')), findsOneWidget);
      expect(container.read(exploreMaxRentProvider), 3500000);
    });

    testWidgets('can be corrected and applied', (tester) async {
      final container = await _pump(tester, setUp: setRent);
      await _openFilters(tester);

      await _enterRent(tester, '0');
      await _enterRent(tester, '2500000');
      expect(find.byKey(const Key('filters_rent_invalid_note')), findsNothing);
      await tapKey(tester, 'filters_apply_button');

      expect(container.read(exploreMaxRentProvider), 2500000);
    });

    testWidgets('can be emptied, which applies no limit', (tester) async {
      final container = await _pump(tester, setUp: setRent);
      await _openFilters(tester);

      await _enterRent(tester, '0');
      await _enterRent(tester, '');
      await tapKey(tester, 'filters_apply_button');

      expect(container.read(exploreMaxRentProvider), isNull);
      expect(find.text('Search results'), findsOneWidget);
    });

    testWidgets('can be dropped with Clear filters', (tester) async {
      final container = await _pump(tester, setUp: setRent);
      await _openFilters(tester);

      await _enterRent(tester, '0');
      await tapKey(tester, 'filters_clear_button');

      expect(container.read(exploreMaxRentProvider), isNull);
      expect(find.text('Search results'), findsOneWidget);
    });

    testWidgets('is emptied by changing the unit, which unblocks Apply', (
      tester,
    ) async {
      await _pump(tester);
      await _openFilters(tester);

      await _enterRent(tester, '0');
      await tapKey(tester, 'rent_limit_unit');
      await tapKey(tester, 'rent_limit_unit_millions');

      expect(_text(tester, 'rent_limit_field'), isEmpty);
      expect(_onApply(tester), isNotNull);
    });

    testWidgets('is replaced by a saved search without a rent limit', (
      tester,
    ) async {
      final container = await _pump(tester);
      await _openFilters(tester);
      await _enterRent(tester, '0');
      await tapKey(tester, 'filters_saved_searches_button');

      // What opening a saved search does.
      container.read(exploreQueryProvider.notifier).setQuery('chilonzor');
      container.read(savedSearchOpensProvider.notifier).record();
      Navigator.of(tester.element(find.text('Preferences screen'))).pop();
      await tester.pumpAndSettle();

      expect(_text(tester, 'rent_limit_field'), isEmpty);
      expect(_onApply(tester), isNotNull);
    });
  });

  group('a draft and the saved searches', () {
    // Nothing is applied, and the saved search has no filters either, so
    // opening it does not change the shared search.
    Future<(ProviderContainer, SavedSearch)> openWithDraft(
      WidgetTester tester,
    ) async {
      final repository = LocalSavedSearchRepository(
        InMemorySavedSearchStore(),
        'user-1',
      );
      final saved = await repository.create(
        const SavedSearchInput(name: 'Everything'),
      );
      final container = await pumpRouterApp(
        tester,
        _router(preferencesRoute: _preferencesRoute),
        overrides: [
          authSessionProvider.overrideWith(_StudentSession.new),
          savedSearchRepositoryProvider.overrideWithValue(repository),
        ],
      );

      await _openFilters(tester);
      await tester.enterText(
        find.byKey(const Key('filters_query_field')),
        'draft',
      );
      await _enterRent(tester, '2500000');
      await tester.tap(find.byKey(const Key('filters_audience_girls')));
      await tester.pump();
      await chooseCampus(tester, 'Campus A University');
      await tapKey(tester, 'filters_saved_searches_button');
      return (container, saved);
    }

    testWidgets('opening a search equal to the applied one drops the draft', (
      tester,
    ) async {
      final (container, saved) = await openWithDraft(tester);

      await tapKey(tester, 'search_open_${saved.id}');
      await _leave<SearchResultsScreen>(tester);
      await _leave<SearchPreferencesScreen>(tester);

      expect(_text(tester, 'filters_query_field'), isEmpty);
      expect(_text(tester, 'rent_limit_field'), isEmpty);
      expect(_chipSelected(tester, 'filters_audience_girls'), isFalse);
      expect(campusFieldText(tester), isEmpty);

      // Apply keeps the opened search instead of the old draft.
      await tapKey(tester, 'filters_apply_button');
      expect(container.read(exploreQueryProvider), isEmpty);
      expect(container.read(exploreMaxRentProvider), isNull);
      expect(container.read(exploreAudienceProvider), isNull);
      expect(container.read(selectedCampusProvider), isNull);
      expect(titlesInOrder(tester), hasLength(4));
    });

    testWidgets('returning without opening a search keeps the draft', (
      tester,
    ) async {
      await openWithDraft(tester);

      await _leave<SearchPreferencesScreen>(tester);

      expect(_text(tester, 'filters_query_field'), 'draft');
      expect(_text(tester, 'rent_limit_field'), '2500000');
      expect(_chipSelected(tester, 'filters_audience_girls'), isTrue);
      expect(campusFieldText(tester), 'Campus A University');
    });
  });

  group('navigation to the new routes', () {
    testWidgets('Apply opens the results when Filters was opened directly', (
      tester,
    ) async {
      final container = await _pump(
        tester,
        initialLocation: '/explore/filters',
      );

      await tester.tap(find.byKey(const Key('filters_audience_girls')));
      await tester.pump();
      await tapKey(tester, 'filters_apply_button');

      expect(find.text('Search results'), findsOneWidget);
      expect(container.read(exploreAudienceProvider), ListingAudience.girls);
    });

    testWidgets('shows a search opened from the saved searches on return', (
      tester,
    ) async {
      final container = await _pump(
        tester,
        setUp: (container) {
          container.read(exploreQueryProvider.notifier).setQuery('old');
          container.read(selectedCampusProvider.notifier).select(testCampusA);
        },
      );
      await _openFilters(tester);
      await tapKey(tester, 'filters_saved_searches_button');

      // What opening a saved search does.
      container.read(exploreQueryProvider.notifier).setQuery('chilonzor');
      container.read(exploreMaxRentProvider.notifier).setMaxRent(2500000);
      container.read(selectedCampusProvider.notifier).clear();
      container.read(savedSearchOpensProvider.notifier).record();
      Navigator.of(tester.element(find.text('Preferences screen'))).pop();
      await tester.pumpAndSettle();

      expect(_text(tester, 'filters_query_field'), 'chilonzor');
      expect(_text(tester, 'rent_limit_field'), '2500000');
      expect(campusFieldText(tester), isEmpty);

      await tapKey(tester, 'filters_apply_button');
      expect(container.read(exploreQueryProvider), 'chilonzor');
      expect(container.read(selectedCampusProvider), isNull);
    });

    testWidgets('the results open the map', (tester) async {
      await _pump(tester);

      await tapKey(tester, 'results_view_map');

      expect(find.text('Map screen'), findsOneWidget);
    });

    testWidgets('the Filters route opens the saved searches', (tester) async {
      await _pump(tester);
      await _openFilters(tester);

      await tapKey(tester, 'filters_saved_searches_button');

      expect(find.text('Preferences screen'), findsOneWidget);
    });
  });
}
