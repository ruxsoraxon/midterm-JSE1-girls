import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';
import 'package:real_landlords_for_students/explore/explore_providers.dart';
import 'package:real_landlords_for_students/models/listing.dart';
import 'package:real_landlords_for_students/search_preferences/saved_search.dart';
import 'package:real_landlords_for_students/search_preferences/saved_search_providers.dart';
import 'package:real_landlords_for_students/search_preferences/saved_search_repository.dart';
import 'package:real_landlords_for_students/search_preferences/search_preferences_screen.dart';
import 'package:real_landlords_for_students/search_results/search_results_providers.dart';
import 'package:real_landlords_for_students/search_results/search_results_screen.dart';

import 'support/search_test_fixtures.dart';

const _student = AuthSession(
  userId: 'user-1',
  email: 'student@example.uz',
  role: UserRole.student,
  roleSelected: true,
  accessToken: 'token-1',
);

const _otherStudent = AuthSession(
  userId: 'user-2',
  email: 'other@example.uz',
  role: UserRole.student,
  roleSelected: true,
  accessToken: 'token-2',
);

const _landlord = AuthSession(
  userId: 'landlord-1',
  email: 'landlord@example.uz',
  role: UserRole.landlord,
  roleSelected: true,
  accessToken: 'token-3',
);

const _noRoleYet = AuthSession(
  userId: 'user-3',
  email: 'new@example.uz',
  role: UserRole.student,
  roleSelected: false,
  accessToken: 'token-4',
);

class _FakeSession extends AuthSessionNotifier {
  _FakeSession(this._session);

  final AuthSession? _session;

  @override
  AuthSession? build() => _session;

  void switchTo(AuthSession session) => state = session;
}

Override _signedInAs(AuthSession? session) =>
    authSessionProvider.overrideWith(() => _FakeSession(session));

const _girlsNearA = SavedSearchInput(
  name: 'Girls near A',
  query: 'chilonzor',
  maxMonthlyRentUzs: 3500000,
  audience: ListingAudience.girls,
  campusId: 'campus_a',
);

GoRouter _router() => GoRouter(
  initialLocation: '/search-preferences',
  routes: [
    GoRoute(
      path: '/search-preferences',
      name: 'search-preferences',
      builder: (context, state) => const SearchPreferencesScreen(),
    ),
    GoRoute(
      path: '/explore/results',
      name: 'search-results',
      builder: (context, state) => const SearchResultsScreen(),
    ),
    stubRoute('/sign-in', 'sign-in', 'Sign in screen'),
    stubRoute('/role-selection', 'role-selection', 'Role screen'),
    stubRoute('/explore/map', 'map-results', 'Map screen'),
    stubRoute('/listings/:id', 'listing-details', 'Details'),
  ],
);

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  AuthSession? session = _student,
  SavedSearchStore? store,
  List<Override> overrides = const [],
  void Function(ProviderContainer container)? setUp,
}) => pumpRouterApp(
  tester,
  _router(),
  overrides: [
    _signedInAs(session),
    if (store != null) savedSearchStoreProvider.overrideWithValue(store),
    ...overrides,
  ],
  setUp: setUp,
);

Future<void> _seed(
  SavedSearchStore store,
  List<SavedSearchInput> inputs, {
  String userId = 'user-1',
}) async {
  final repository = LocalSavedSearchRepository(store, userId);
  for (final input in inputs) {
    await repository.create(input);
  }
}

/// Opens the editor with a tap on [openKey], fills the name and saves.
Future<void> _saveEditorAs(WidgetTester tester, String name) async {
  await tester.enterText(
    find.byKey(const Key('saved_search_name_field')),
    name,
  );
  await tester.pump();
  await tapKey(tester, 'saved_search_save_button');
}

Finder _cardText(String prefix, String id) => find.byKey(Key('$prefix$id'));

String _firstId(List<SavedSearch> searches) => searches.first.id;

/// A repository whose create finishes when the test says so.
class _SlowRepository extends LocalSavedSearchRepository {
  _SlowRepository(super.store, super.userId);

  final Completer<void> gate = Completer<void>();

  @override
  Future<SavedSearch> create(SavedSearchInput input) async {
    await gate.future;
    return super.create(input);
  }
}

/// A repository that fails the way the server can.
class _FailingRepository implements SavedSearchRepository {
  _FailingRepository(this.failure, {this.failListOnce = false});

  final SavedSearchFailure failure;
  final bool failListOnce;
  int listCalls = 0;

  @override
  Future<List<SavedSearch>> list() async {
    listCalls++;
    if (!failListOnce || listCalls == 1) throw SavedSearchException(failure);
    return const [];
  }

  @override
  Future<SavedSearch> create(SavedSearchInput input) async =>
      throw SavedSearchException(failure);

  @override
  Future<SavedSearch> update(String id, SavedSearchInput input) async =>
      throw SavedSearchException(failure);

  @override
  Future<void> delete(String id) async => throw SavedSearchException(failure);
}

void main() {
  group('LocalSavedSearchRepository', () {
    test('creates, lists newest first, updates and deletes', () async {
      final repository = LocalSavedSearchRepository(
        InMemorySavedSearchStore(),
        'user-1',
      );

      final first = await repository.create(
        const SavedSearchInput(name: 'First'),
      );
      final second = await repository.create(_girlsNearA);

      expect(
        [for (final s in await repository.list()) s.name],
        ['Girls near A', 'First'],
      );
      expect(second.campusId, 'campus_a');
      expect(second.maxMonthlyRentUzs, 3500000);
      expect(second.audience, ListingAudience.girls);

      final updated = await repository.update(
        first.id,
        const SavedSearchInput(name: 'Renamed', query: 'yunusobod'),
      );
      expect(updated.id, first.id);
      expect(updated.createdAt, first.createdAt);
      expect((await repository.list()).last.name, 'Renamed');

      await repository.delete(first.id);
      expect(
        [for (final s in await repository.list()) s.name],
        ['Girls near A'],
      );
    });

    test('survives a restart of the app', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      await LocalSavedSearchRepository(
        SharedPreferencesSavedSearchStore(preferences),
        'user-1',
      ).create(_girlsNearA);

      // A new repository over the same storage, as after a restart.
      final restarted = await LocalSavedSearchRepository(
        SharedPreferencesSavedSearchStore(preferences),
        'user-1',
      ).list();

      expect(restarted, hasLength(1));
      expect(restarted.single.name, 'Girls near A');
      expect(restarted.single.query, 'chilonzor');
      expect(restarted.single.maxMonthlyRentUzs, 3500000);
      expect(restarted.single.audience, ListingAudience.girls);
      expect(restarted.single.campusId, 'campus_a');
    });

    test('keeps each account\'s searches separate', () async {
      final store = InMemorySavedSearchStore();
      await LocalSavedSearchRepository(store, 'user-1').create(_girlsNearA);

      expect(await LocalSavedSearchRepository(store, 'user-2').list(), isEmpty);
      expect(
        await LocalSavedSearchRepository(store, 'user-1').list(),
        hasLength(1),
      );
    });

    test('keeps a search with no filters and no campus', () async {
      final repository = LocalSavedSearchRepository(
        InMemorySavedSearchStore(),
        'user-1',
      );
      await repository.create(const SavedSearchInput(name: 'Everything'));

      final saved = (await repository.list()).single;
      expect(saved.query, isEmpty);
      expect(saved.maxMonthlyRentUzs, isNull);
      expect(saved.audience, isNull);
      expect(saved.campusId, isNull);
    });

    test('ignores unreadable stored data', () async {
      final store = InMemorySavedSearchStore();
      await store.write('saved_searches.user-1', 'not json');

      expect(await LocalSavedSearchRepository(store, 'user-1').list(), isEmpty);
    });

    test('skips one damaged row and keeps the others', () async {
      final store = InMemorySavedSearchStore();
      await _seed(store, [_girlsNearA]);
      final rows =
          jsonDecode((await store.read('saved_searches.user-1'))!) as List;
      await store.write(
        'saved_searches.user-1',
        jsonEncode([
          {'id': 5},
          ...rows,
        ]),
      );

      final searches = await LocalSavedSearchRepository(store, 'user-1').list();
      expect(searches.single.name, 'Girls near A');
    });
  });

  group('SupabaseSavedSearchRepository', () {
    const config = SupabaseConfig(
      url: 'https://example.supabase.co',
      publishableKey: 'publishable',
    );

    Map<String, dynamic> row(String id, String name) => {
      'id': id,
      'name': name,
      'query_text': 'chilonzor',
      'max_monthly_rent_uzs': 3500000,
      'audience': 'girls',
      'campus_id': 'campus_a',
      'created_at': '2026-12-20T10:00:00Z',
    };

    SupabaseSavedSearchRepository repositoryFor(
      Future<http.Response> Function(http.Request request) handler,
    ) => SupabaseSavedSearchRepository(
      config: config,
      accessToken: 'user-token',
      client: MockClient(handler),
    );

    test('lists the account\'s searches with its own access token', () async {
      late http.Request seen;
      final repository = repositoryFor((request) async {
        seen = request;
        return http.Response(jsonEncode([row('s1', 'One')]), 200);
      });

      final searches = await repository.list();

      expect(seen.method, 'GET');
      expect(seen.url.path, '/rest/v1/saved_searches');
      expect(seen.url.queryParameters['order'], 'created_at.desc');
      expect(seen.headers['Authorization'], 'Bearer user-token');
      expect(seen.headers['apikey'], 'publishable');
      expect(searches.single.name, 'One');
      expect(searches.single.audience, ListingAudience.girls);
      expect(searches.single.campusId, 'campus_a');
    });

    test('creates a row with only the editable columns', () async {
      late http.Request seen;
      final repository = repositoryFor((request) async {
        seen = request;
        return http.Response(jsonEncode([row('s2', 'Girls near A')]), 201);
      });

      final created = await repository.create(_girlsNearA);

      expect(seen.method, 'POST');
      expect(seen.headers['Prefer'], 'return=representation');
      expect(jsonDecode(seen.body), {
        'name': 'Girls near A',
        'query_text': 'chilonzor',
        'max_monthly_rent_uzs': 3500000,
        'audience': 'girls',
        'campus_id': 'campus_a',
      });
      expect(created.id, 's2');
    });

    test('updates and deletes one row by ID', () async {
      final seen = <http.Request>[];
      final repository = repositoryFor((request) async {
        seen.add(request);
        return request.method == 'PATCH'
            ? http.Response(jsonEncode([row('s3', 'Renamed')]), 200)
            : http.Response('', 204);
      });

      final updated = await repository.update(
        's3',
        const SavedSearchInput(name: 'Renamed'),
      );
      await repository.delete('s3');

      expect(seen[0].method, 'PATCH');
      expect(seen[0].url.queryParameters['id'], 'eq.s3');
      expect(updated.name, 'Renamed');
      expect(seen[1].method, 'DELETE');
      expect(seen[1].url.queryParameters['id'], 'eq.s3');
    });

    test('reports an update of a search that no longer exists', () async {
      final repository = repositoryFor(
        (request) async => http.Response('[]', 200),
      );

      await expectLater(
        repository.update('gone', const SavedSearchInput(name: 'X')),
        throwsA(isA<SavedSearchException>()),
      );
    });

    test('asks the person to sign in again after a 401', () async {
      final repository = repositoryFor(
        (request) async => http.Response('{"message":"JWT expired"}', 401),
      );

      await expectLater(
        repository.list(),
        throwsA(
          isA<SavedSearchException>().having(
            (e) => e.failure,
            'failure',
            SavedSearchFailure.signInRequired,
          ),
        ),
      );
    });

    test('says students only after a 403', () async {
      // What row-level security answers for a landlord or an account that has
      // not finished role selection.
      final repository = repositoryFor(
        (request) async => http.Response(
          '{"code":"42501","message":"new row violates row-level security"}',
          403,
        ),
      );

      await expectLater(
        repository.create(_girlsNearA),
        throwsA(
          isA<SavedSearchException>().having(
            (e) => e.failure,
            'failure',
            SavedSearchFailure.studentsOnly,
          ),
        ),
      );
    });

    test('reports a network failure', () async {
      final repository = repositoryFor(
        (request) async => throw http.ClientException('offline'),
      );

      await expectLater(
        repository.list(),
        throwsA(
          isA<SavedSearchException>().having(
            (e) => e.failure,
            'failure',
            SavedSearchFailure.network,
          ),
        ),
      );
    });
  });

  test('a save that ends after an account switch stays private', () async {
    final store = InMemorySavedSearchStore();
    final slow = _SlowRepository(store, 'user-1');
    final container = ProviderContainer(
      overrides: [
        _signedInAs(_student),
        savedSearchRepositoryProvider.overrideWith((ref) {
          final session = ref.watch(authSessionProvider);
          return session?.userId == 'user-1'
              ? slow
              : LocalSavedSearchRepository(store, 'user-2');
        }),
      ],
    );
    addTearDown(container.dispose);
    container.listen(savedSearchesProvider, (previous, next) {});
    await container.read(savedSearchesProvider.future);

    final saving = container
        .read(savedSearchesProvider.notifier)
        .add(_girlsNearA);
    (container.read(authSessionProvider.notifier) as _FakeSession).switchTo(
      _otherStudent,
    );
    slow.gate.complete();
    await saving;

    expect(await container.read(savedSearchesProvider.future), isEmpty);
    expect(await slow.list(), hasLength(1));
  });

  group('Search preferences route', () {
    testWidgets('asks a signed-out visitor to sign in', (tester) async {
      await _pump(tester, session: null);

      expect(find.byKey(const Key('search_prefs_signed_out')), findsOneWidget);
      expect(find.byKey(const Key('search_prefs_new_button')), findsNothing);

      await tapKey(tester, 'search_prefs_sign_in_button');
      expect(find.text('Sign in screen'), findsOneWidget);
    });

    testWidgets('tells a landlord this is for students', (tester) async {
      await _pump(tester, session: _landlord);

      expect(
        find.byKey(const Key('search_prefs_students_only')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('search_prefs_new_button')), findsNothing);
    });

    testWidgets('asks an account without a role to choose one', (tester) async {
      await _pump(tester, session: _noRoleYet);

      expect(find.byKey(const Key('search_prefs_role_needed')), findsOneWidget);
      expect(find.byKey(const Key('search_prefs_new_button')), findsNothing);

      await tapKey(tester, 'search_prefs_choose_role_button');
      expect(find.text('Role screen'), findsOneWidget);
    });

    testWidgets('shows an empty state for a student with no searches', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.byKey(const Key('search_prefs_empty')), findsOneWidget);
      expect(find.byKey(const Key('search_prefs_new_button')), findsOneWidget);
    });

    testWidgets('lists saved searches with their campus and filters', (
      tester,
    ) async {
      final store = InMemorySavedSearchStore();
      await _seed(store, [_girlsNearA, const SavedSearchInput(name: 'Any')]);
      final container = await _pump(tester, store: store);
      final searches = await container.read(savedSearchesProvider.future);
      final girls = searches.last.id;
      final any = searches.first.id;

      expect(find.text('Girls near A'), findsOneWidget);
      expect(
        tester.widget<Text>(_cardText('search_summary_', girls)).data,
        '"chilonzor" · Up to 3 500 000 UZS / month · Girls · '
        'Near Campus A University',
      );
      expect(
        tester.widget<Text>(_cardText('search_summary_', any)).data,
        'All listings',
      );
    });

    testWidgets('creates a saved search from the current search', (
      tester,
    ) async {
      final store = InMemorySavedSearchStore();
      final container = await _pump(
        tester,
        store: store,
        setUp: (container) {
          container.read(exploreQueryProvider.notifier).setQuery('chilonzor');
          container.read(exploreMaxRentProvider.notifier).setMaxRent(3000000);
          container
              .read(exploreAudienceProvider.notifier)
              .select(ListingAudience.girls);
          container.read(selectedCampusProvider.notifier).select(testCampusA);
        },
      );

      await tapKey(tester, 'search_prefs_new_button');
      // The editor starts from the current search.
      expect(
        tester
            .widget<TextField>(
              find.byKey(const Key('saved_search_query_field')),
            )
            .controller!
            .text,
        'chilonzor',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('rent_limit_field')))
            .controller!
            .text,
        '3000000',
      );
      expect(campusFieldText(tester), 'Campus A University');
      await _saveEditorAs(tester, 'Near campus');

      final saved = await container.read(savedSearchesProvider.future);
      expect(saved.single.name, 'Near campus');
      expect(saved.single.query, 'chilonzor');
      expect(saved.single.maxMonthlyRentUzs, 3000000);
      expect(saved.single.audience, ListingAudience.girls);
      expect(saved.single.campusId, 'campus_a');
      expect(find.text('Near campus'), findsOneWidget);
      // It was written to the store.
      expect(
        await LocalSavedSearchRepository(store, 'user-1').list(),
        hasLength(1),
      );
    });

    testWidgets('the X clears the suggested name for a new one', (
      tester,
    ) async {
      final container = await _pump(tester);
      final nameField = find.byKey(const Key('saved_search_name_field'));
      final clearButton = find.byKey(const Key('saved_search_name_clear'));
      TextField field() => tester.widget<TextField>(nameField);

      await tapKey(tester, 'search_prefs_new_button');
      expect(field().controller!.text, 'My search');

      await tapKey(tester, 'saved_search_name_clear');
      expect(field().controller!.text, isEmpty);
      expect(field().focusNode!.hasFocus, isTrue);
      // Nothing left to clear.
      expect(clearButton, findsNothing);

      await tester.enterText(nameField, 'Near work');
      await tester.pump();
      expect(clearButton, findsOneWidget);

      await tapKey(tester, 'saved_search_save_button');
      final saved = await container.read(savedSearchesProvider.future);
      expect(saved.single.name, 'Near work');
    });

    testWidgets('needs a name to save', (tester) async {
      final container = await _pump(tester);

      await tapKey(tester, 'search_prefs_new_button');
      await tester.enterText(
        find.byKey(const Key('saved_search_name_field')),
        '  ',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('saved_search_save_button')));
      await tester.pump();

      expect(find.text('Give this search a name.'), findsOneWidget);
      expect(await container.read(savedSearchesProvider.future), isEmpty);
    });

    testWidgets('an invalid rent blocks Save until it is corrected', (
      tester,
    ) async {
      final store = InMemorySavedSearchStore();
      await _seed(store, [_girlsNearA]);
      final container = await _pump(tester, store: store);
      final id = _firstId(await container.read(savedSearchesProvider.future));
      Future<int?> savedRent() async => (await LocalSavedSearchRepository(
        store,
        'user-1',
      ).list()).single.maxMonthlyRentUzs;

      await tapKey(tester, 'search_edit_$id');
      await tester.enterText(find.byKey(const Key('rent_limit_field')), '0');
      await tester.pump();

      expect(
        find.byKey(const Key('saved_search_rent_invalid_note')),
        findsOneWidget,
      );
      await tapKey(tester, 'saved_search_save_button');
      // The editor is still open and the saved limit was not dropped.
      expect(find.text('Edit saved search'), findsOneWidget);
      expect(await savedRent(), 3500000);

      await tester.enterText(
        find.byKey(const Key('rent_limit_field')),
        '2000000',
      );
      await tester.pump();
      await tapKey(tester, 'saved_search_save_button');
      expect(find.text('Edit saved search'), findsNothing);
      expect(await savedRent(), 2000000);
    });

    group('search text limit', () {
      final queryField = find.byKey(const Key('saved_search_query_field'));

      testWidgets('saves 200 characters and does not accept more', (
        tester,
      ) async {
        final container = await _pump(tester);

        await tapKey(tester, 'search_prefs_new_button');
        await tester.enterText(queryField, 'a' * 201);
        await _saveEditorAs(tester, 'Long');

        final saved = await container.read(savedSearchesProvider.future);
        expect(saved.single.query, 'a' * 200);
      });

      testWidgets('blocks a longer search that came from Explore', (
        tester,
      ) async {
        final container = await _pump(
          tester,
          setUp: (container) =>
              container.read(exploreQueryProvider.notifier).setQuery('a' * 201),
        );

        await tapKey(tester, 'search_prefs_new_button');
        await tapKey(tester, 'saved_search_save_button');

        expect(find.text('Use 200 characters or fewer.'), findsOneWidget);
        expect(await container.read(savedSearchesProvider.future), isEmpty);

        await tester.enterText(queryField, 'a' * 200);
        await tester.pump();
        await tapKey(tester, 'saved_search_save_button');
        expect(
          await container.read(savedSearchesProvider.future),
          hasLength(1),
        );
      });

      test('counts the way the database does', () {
        expect(SavedSearchInput.fits('a' * 200, 200), isTrue);
        expect(SavedSearchInput.fits('a' * 201, 200), isFalse);
        // One emoji to a text field, five code points to Postgres.
        const family = '\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}';
        expect(SavedSearchInput.fits(family * 40, 200), isTrue);
        expect(SavedSearchInput.fits(family * 41, 200), isFalse);
      });
    });

    testWidgets('edits a saved search, including campus and filters', (
      tester,
    ) async {
      final store = InMemorySavedSearchStore();
      await _seed(store, [_girlsNearA]);
      final container = await _pump(tester, store: store);
      final id = _firstId(await container.read(savedSearchesProvider.future));

      await tapKey(tester, 'search_edit_$id');
      await tester.enterText(
        find.byKey(const Key('rent_limit_field')),
        '2000000',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('saved_search_audience_boys')));
      await tester.pump();
      await chooseCampus(tester, 'Campus B University');
      await _saveEditorAs(tester, 'Boys near B');

      final saved = (await container.read(savedSearchesProvider.future)).single;
      expect(saved.id, id);
      expect(saved.name, 'Boys near B');
      expect(saved.maxMonthlyRentUzs, 2000000);
      expect(saved.audience, ListingAudience.boys);
      expect(saved.campusId, 'campus_b');
      expect(
        tester.widget<Text>(_cardText('search_summary_', id)).data,
        '"chilonzor" · Up to 2 000 000 UZS / month · Boys · '
        'Near Campus B University',
      );
    });

    testWidgets('cancelling the editor changes nothing', (tester) async {
      final store = InMemorySavedSearchStore();
      await _seed(store, [_girlsNearA]);
      final container = await _pump(tester, store: store);
      final id = _firstId(await container.read(savedSearchesProvider.future));

      await tapKey(tester, 'search_edit_$id');
      await tester.enterText(
        find.byKey(const Key('saved_search_name_field')),
        'Changed',
      );
      await tapKey(tester, 'saved_search_cancel_button');

      expect(find.text('Girls near A'), findsOneWidget);
      expect(find.text('Changed'), findsNothing);
    });

    testWidgets('removes a saved search after confirming', (tester) async {
      final store = InMemorySavedSearchStore();
      await _seed(store, [_girlsNearA]);
      final container = await _pump(tester, store: store);
      final id = _firstId(await container.read(savedSearchesProvider.future));

      await tapKey(tester, 'search_remove_$id');
      expect(find.text('Remove this search?'), findsOneWidget);
      await tapKey(tester, 'search_remove_cancel');
      expect(find.text('Girls near A'), findsOneWidget);

      await tapKey(tester, 'search_remove_$id');
      await tapKey(tester, 'search_remove_confirm');

      expect(find.text('Girls near A'), findsNothing);
      expect(find.byKey(const Key('search_prefs_empty')), findsOneWidget);
      expect(await LocalSavedSearchRepository(store, 'user-1').list(), isEmpty);
    });

    testWidgets('reopens a saved search with its campus and filters', (
      tester,
    ) async {
      final store = InMemorySavedSearchStore();
      await _seed(store, [_girlsNearA]);
      final container = await _pump(tester, store: store);
      final id = _firstId(await container.read(savedSearchesProvider.future));

      await tapKey(tester, 'search_open_$id');

      expect(container.read(exploreQueryProvider), 'chilonzor');
      expect(container.read(exploreMaxRentProvider), 3500000);
      expect(container.read(exploreAudienceProvider), ListingAudience.girls);
      expect(container.read(selectedCampusProvider)?.id, 'campus_a');
      // The results show the restored search.
      expect(find.text('Search results'), findsOneWidget);
      expect(find.text('"chilonzor"'), findsOneWidget);
      expect(find.text('Distance from Campus A University'), findsOneWidget);
      expect(titlesInOrder(tester), ['Room Mid', 'Room Near']);
    });

    testWidgets('reopens a search whose campus is gone, without a campus', (
      tester,
    ) async {
      final store = InMemorySavedSearchStore();
      await _seed(store, [
        const SavedSearchInput(
          name: 'Old',
          query: 'chilonzor',
          campusId: 'gone',
        ),
      ]);
      final container = await _pump(
        tester,
        store: store,
        setUp: (container) {
          container.read(selectedCampusProvider.notifier).select(testCampusB);
        },
      );
      final id = _firstId(await container.read(savedSearchesProvider.future));
      expect(
        tester.widget<Text>(_cardText('search_summary_', id)).data,
        '"chilonzor" · Campus no longer available',
      );

      await tapKey(tester, 'search_open_$id');

      expect(container.read(selectedCampusProvider), isNull);
      expect(find.text('Search results'), findsOneWidget);
      expect(find.byKey(const Key('results_campus_label')), findsNothing);
    });

    testWidgets('keeps saved searches after a restart for the same account', (
      tester,
    ) async {
      final store = InMemorySavedSearchStore();
      await _pump(tester, store: store);
      await tapKey(tester, 'search_prefs_new_button');
      await _saveEditorAs(tester, 'Kept');
      expect(find.text('Kept'), findsOneWidget);

      // A new app run: a new container over the same stored data.
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, store: store);

      expect(find.text('Kept'), findsOneWidget);
    });

    testWidgets('does not show another account\'s searches', (tester) async {
      final store = InMemorySavedSearchStore();
      await _seed(store, [_girlsNearA]);

      await _pump(tester, store: store, session: _otherStudent);

      expect(find.text('Girls near A'), findsNothing);
      expect(find.byKey(const Key('search_prefs_empty')), findsOneWidget);
    });

    testWidgets('shows an error with Retry when loading fails', (tester) async {
      final repository = _FailingRepository(
        SavedSearchFailure.network,
        failListOnce: true,
      );
      await _pump(
        tester,
        overrides: [
          savedSearchRepositoryProvider.overrideWithValue(repository),
        ],
      );

      expect(find.byKey(const Key('search_prefs_error')), findsOneWidget);
      expect(find.byKey(const Key('search_prefs_empty')), findsNothing);

      await tapKey(tester, 'search_prefs_retry_button');

      expect(find.byKey(const Key('search_prefs_error')), findsNothing);
      expect(find.byKey(const Key('search_prefs_empty')), findsOneWidget);
    });

    testWidgets('asks to sign in again when saving is rejected', (
      tester,
    ) async {
      final repository = _FailingRepository(
        SavedSearchFailure.signInRequired,
        failListOnce: true,
      );
      // The first list call fails; retry to reach the list, then save.
      await _pump(
        tester,
        overrides: [
          savedSearchRepositoryProvider.overrideWithValue(repository),
        ],
      );
      await tapKey(tester, 'search_prefs_retry_button');

      await tapKey(tester, 'search_prefs_new_button');
      await _saveEditorAs(tester, 'Rejected');

      expect(find.text('Please sign in again.'), findsOneWidget);
    });
  });
}
