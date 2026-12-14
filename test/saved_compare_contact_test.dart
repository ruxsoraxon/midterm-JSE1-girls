import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/data/listing_repository.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';
import 'package:real_landlords_for_students/listing_details/contact_landlord_screen.dart';
import 'package:real_landlords_for_students/saved/saved_providers.dart';
import 'package:real_landlords_for_students/saved/saved_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

AuthSession _studentSession({
  String userId = 'student-1',
  String email = 'student1@newuu.uz',
}) {
  return AuthSession(
    userId: userId,
    email: email,
    role: UserRole.student,
    roleSelected: true,
    accessToken: 'token-$userId',
    refreshToken: 'refresh-$userId',
  );
}

class _SignedInSessionNotifier extends AuthSessionNotifier {
  @override
  AuthSession? build() => _studentSession(userId: 'student-no-phone');
}

void main() {
  test('default phone dialer launches tel links externally', () async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return true;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final launched = await container.read(phoneDialerProvider)(
      Uri(scheme: 'tel', path: '+998901112233'),
    );

    expect(launched, isTrue);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'launch');
    expect(
      (calls.single.arguments as Map<dynamic, dynamic>)['url'],
      'tel:+998901112233',
    );
  });

  group('Issue #30 — Saved listings persistence', () {
    test('LocalSavedListingsRepository persists per account across restarts', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalSavedListingsRepository(prefs);

      final alice = _studentSession(
        userId: 'alice-id',
        email: 'alice@newuu.uz',
      );
      final bob = _studentSession(userId: 'bob-id', email: 'bob@newuu.uz');

      await repo.saveListing('lst-1', session: alice);
      await repo.saveListing('lst-2', session: alice);
      await repo.saveListing('lst-3', session: bob);

      // Simulate app restart with a fresh repository backed by the same prefs.
      final restartedRepo = LocalSavedListingsRepository(prefs);
      expect(await restartedRepo.loadSavedIds(session: alice), {
        'lst-1',
        'lst-2',
      });
      expect(await restartedRepo.loadSavedIds(session: bob), {'lst-3'});

      await restartedRepo.unsaveListing('lst-1', session: alice);
      expect(await restartedRepo.loadSavedIds(session: alice), {'lst-2'});
    });

    test(
      'SupabaseSavedListingsRepository syncs insert/select/delete with session',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final remoteRows = [];

        const config = SupabaseConfig(
          url: 'https://example.supabase.co',
          publishableKey: 'sb_publishable_test',
        );

        final mockHttp = MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer token-student-1');
          if (request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            remoteRows.add({
              'user_id': body['user_id'],
              'listing_id': body['listing_id'],
            });
            return http.Response('', 201);
          }
          if (request.method == 'GET') {
            return http.Response(jsonEncode(remoteRows), 200);
          }
          if (request.method == 'DELETE') {
            remoteRows.clear();
            return http.Response('', 204);
          }
          return http.Response('Unhandled', 400);
        });

        final repo = SupabaseSavedListingsRepository(
          clientFactory: (token) => SupabaseRestClient(
            config: config,
            client: mockHttp,
            accessToken: token,
          ),
          localCache: LocalSavedListingsRepository(prefs),
        );

        final session = _studentSession();
        await repo.saveListing('lst-10', session: session);
        expect(await repo.loadSavedIds(session: session), {'lst-10'});

        await repo.unsaveListing('lst-10', session: session);
        expect(await repo.loadSavedIds(session: session), isEmpty);
      },
    );
  });

  group('Issue #30 — Saved listings compare flow', () {
    testWidgets('requires >= 2 selected listings and compares side by side', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final router = App.createAppRouter(initialLocation: '/saved');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: App(router: router),
        ),
      );
      await tester.pumpAndSettle();

      final element = tester.element(find.byType(App));
      final container = ProviderScope.containerOf(element);
      final listings = container
          .read(listingRepositoryProvider)
          .getAllListings();
      expect(listings.length, greaterThanOrEqualTo(2));

      await container
          .read(savedListingIdsProvider.notifier)
          .save(listings[0].id);
      await container
          .read(savedListingIdsProvider.notifier)
          .save(listings[1].id);
      await tester.pumpAndSettle();

      // With 0 or 1 selected, Compare button is disabled.
      expect(
        find.text('Select at least 2 saved listings to compare'),
        findsOneWidget,
      );
      FilledButton compareButton = tester.widget(
        find.byKey(const Key('compare_selected_button')),
      );
      expect(compareButton.onPressed, isNull);

      await tester.tap(find.byKey(Key('select_compare_${listings[0].id}')));
      await tester.pumpAndSettle();
      compareButton = tester.widget(
        find.byKey(const Key('compare_selected_button')),
      );
      expect(compareButton.onPressed, isNull);

      // Selecting a second listing enables Compare.
      await tester.tap(find.byKey(Key('select_compare_${listings[1].id}')));
      await tester.pumpAndSettle();
      compareButton = tester.widget(
        find.byKey(const Key('compare_selected_button')),
      );
      expect(compareButton.onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('compare_selected_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('compare_listings_table')), findsOneWidget);
      expect(find.text('Monthly rent'), findsOneWidget);
      expect(find.text('District'), findsOneWidget);
      expect(find.text('Room count'), findsOneWidget);
      expect(find.text('Property type'), findsOneWidget);
      expect(find.text('Amenities'), findsOneWidget);
    });
  });

  group('Issue #30 — Contact landlord & profile phone rules', () {
    testWidgets(
      'requires sign-in, shows unverified landlord phone, and enforces profile phone for viewing requests',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        Uri? dialedUri;
        final router = App.createAppRouter(initialLocation: '/');

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              phoneDialerProvider.overrideWithValue((uri) async {
                dialedUri = uri;
                return true;
              }),
            ],
            child: App(router: router),
          ),
        );
        await tester.pumpAndSettle();

        final element = tester.element(find.byType(App));
        final container = ProviderScope.containerOf(element);
        final listing = container
            .read(listingRepositoryProvider)
            .getAllListings()
            .first;

        // Open Explore -> first listing -> Contact landlord while signed out.
        await tester.tap(find.text('Browse rooms'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(listing.title).first);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('contact_landlord_button')),
          200,
        );
        await tester.tap(find.byKey(const Key('contact_landlord_button')));
        await tester.pumpAndSettle();

        // Signed-out users cannot see the landlord phone number.
        expect(find.byKey(const Key('landlord_phone_text')), findsNothing);
        expect(find.byKey(const Key('contact_sign_in_button')), findsOneWidget);

        // Re-pump with a signed-in student session that has no profile phone yet.
        final signedInRouter = App.createAppRouter(
          initialLocation: '/listings/${listing.id}/contact',
        );
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              authSessionProvider.overrideWith(_SignedInSessionNotifier.new),
              phoneDialerProvider.overrideWithValue((uri) async {
                dialedUri = uri;
                return true;
              }),
            ],
            child: App(router: signedInRouter),
          ),
        );
        await tester.pumpAndSettle();

        // Now landlord phone + unverified disclaimer + call button are visible.
        expect(find.byKey(const Key('landlord_phone_text')), findsOneWidget);
        expect(
          find.byKey(const Key('landlord_phone_unverified_notice')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('call_landlord_button')));
        await tester.pumpAndSettle();
        expect(dialedUri?.scheme, 'tel');

        // Missing profile phone blocks viewing request until saved to profile.
        expect(
          find.byKey(const Key('missing_profile_phone_prompt')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('contact_submit_viewing_button')),
          findsNothing,
        );

        await tester.enterText(
          find.byKey(const Key('profile_phone_input')),
          '+998 90 111 22 33',
        );
        await tester.tap(find.byKey(const Key('save_profile_phone_button')));
        await tester.pumpAndSettle();

        // Profile phone is now reused on the viewing request form.
        expect(
          find.text('Your profile phone: +998 90 111 22 33'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('contact_submit_viewing_button')),
          findsOneWidget,
        );
      },
    );
  });
}
