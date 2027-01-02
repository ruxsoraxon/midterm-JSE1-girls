import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';
import 'package:real_landlords_for_students/auth/session_store.dart';
import 'package:real_landlords_for_students/auth/shared_preferences_session_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late FakeAuthService service;
  late InMemorySessionStore store;

  /// A new container stands in for the app starting again.
  ProviderContainer launchApp() {
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(service),
        sessionStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    service = FakeAuthService();
    store = InMemorySessionStore();
  });

  test('a signed-in person is restored on the next launch', () async {
    final first = launchApp();
    final notifier = first.read(authSessionProvider.notifier);
    await notifier.signUp(email: 'a@example.com', password: 'secret123');
    await notifier.selectRole(role: UserRole.student);

    final second = launchApp();
    expect(second.read(authSessionProvider), isNull);

    await second.read(authSessionProvider.notifier).restore();

    final session = second.read(authSessionProvider);
    expect(session?.email, 'a@example.com');
    expect(session?.roleSelected, isTrue);
  });

  test('a person who never chose a role is restored without one', () async {
    final first = launchApp();
    await first
        .read(authSessionProvider.notifier)
        .signUp(email: 'a@example.com', password: 'secret123');

    final second = launchApp();
    await second.read(authSessionProvider.notifier).restore();

    expect(second.read(authSessionProvider)?.roleSelected, isFalse);
  });

  test('a sample account keeps its ID between app runs', () async {
    Future<String> idFor(FakeAuthService service, String email) async =>
        (await service.signUp(email: email, password: 'secret123'))!.userId;

    final firstRun = await idFor(FakeAuthService(), 'a@example.com');
    // Saved data is stored per ID, so another person must not get this one.
    expect(await idFor(FakeAuthService(), 'b@example.com'), isNot(firstRun));
    expect(await idFor(FakeAuthService(), 'A@example.com '), firstRun);
  });

  test('signing out forgets the saved session', () async {
    final first = launchApp();
    final notifier = first.read(authSessionProvider.notifier);
    await notifier.signUp(email: 'a@example.com', password: 'secret123');
    await notifier.signOut();

    expect(await store.readRefreshToken(), isNull);

    final second = launchApp();
    await second.read(authSessionProvider.notifier).restore();
    expect(second.read(authSessionProvider), isNull);
  });

  test('an invalid saved token is cleared', () async {
    await store.saveRefreshToken('stale-token');

    final app = launchApp();
    await app.read(authSessionProvider.notifier).restore();

    expect(app.read(authSessionProvider), isNull);
    expect(await store.readRefreshToken(), isNull);
  });

  test('an unreachable server keeps the saved token', () async {
    final first = launchApp();
    await first
        .read(authSessionProvider.notifier)
        .signUp(email: 'a@example.com', password: 'secret123');
    final saved = await store.readRefreshToken();
    expect(saved, isNotNull);

    service.failWith = AuthFailureReason.network;
    final second = launchApp();
    await second.read(authSessionProvider.notifier).restore();

    expect(second.read(authSessionProvider), isNull);
    expect(await store.readRefreshToken(), saved);
  });

  test('SharedPreferencesSessionStore saves, reads and clears', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final prefsStore = SharedPreferencesSessionStore(preferences);

    expect(await prefsStore.readRefreshToken(), isNull);
    await prefsStore.saveRefreshToken('token-1');
    expect(await prefsStore.readRefreshToken(), 'token-1');
    await prefsStore.clear();
    expect(await prefsStore.readRefreshToken(), isNull);
  });
}
