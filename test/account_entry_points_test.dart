import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';

Future<ProviderContainer> _container(
  FakeAuthService service, {
  UserRole? role,
}) async {
  final container = ProviderContainer(
    overrides: [authServiceProvider.overrideWithValue(service)],
  );
  addTearDown(container.dispose);
  if (role != null) {
    final session = await service.signUp(
      email: 'aziza@example.com',
      password: 'secret123',
    );
    await service.selectRole(
      session: session!,
      role: role,
      phone: role == UserRole.landlord ? '+998901234567' : null,
    );
    await container
        .read(authSessionProvider.notifier)
        .signIn(email: 'aziza@example.com', password: 'secret123');
  }
  return container;
}

Future<void> _pump(
  WidgetTester tester,
  ProviderContainer container,
  String location,
) async {
  final router = App.createAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: App(router: router),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a student reaches settings from Welcome', (tester) async {
    final container = await _container(
      FakeAuthService(),
      role: UserRole.student,
    );
    await _pump(tester, container, '/');

    await _tap(tester, 'welcome_account_settings_button');

    expect(find.byKey(const Key('settings_name_field')), findsOneWidget);
  });

  testWidgets('a landlord reaches settings from Welcome', (tester) async {
    final container = await _container(
      FakeAuthService(),
      role: UserRole.landlord,
    );
    await _pump(tester, container, '/');

    await _tap(tester, 'welcome_account_settings_button');

    expect(find.byKey(const Key('settings_name_field')), findsOneWidget);
    expect(find.text('Landlord'), findsOneWidget);
  });

  testWidgets('signed out, Welcome has no settings button', (tester) async {
    final container = await _container(FakeAuthService());
    await _pump(tester, container, '/');

    expect(
      find.byKey(const Key('welcome_account_settings_button')),
      findsNothing,
    );
  });

  testWidgets('the account menu opens settings when signed in', (tester) async {
    final container = await _container(
      FakeAuthService(),
      role: UserRole.student,
    );
    await _pump(tester, container, '/explore');

    await _tap(tester, 'account_menu_button');
    await _tap(tester, 'menu_account_settings_item');

    expect(find.byKey(const Key('settings_name_field')), findsOneWidget);
  });

  testWidgets('the account menu has no settings item when signed out', (
    tester,
  ) async {
    final container = await _container(FakeAuthService());
    await _pump(tester, container, '/explore');

    await _tap(tester, 'account_menu_button');

    expect(find.byKey(const Key('menu_sign_in_item')), findsOneWidget);
    expect(find.byKey(const Key('menu_account_settings_item')), findsNothing);
  });

  testWidgets('opening /account signed out explains and offers sign-in', (
    tester,
  ) async {
    final container = await _container(FakeAuthService());
    await _pump(tester, container, '/account');

    expect(find.byKey(const Key('account_signed_out_notice')), findsOneWidget);
  });
}
