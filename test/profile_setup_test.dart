import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';

Future<ProviderContainer> _signedIn(
  FakeAuthService service, {
  UserRole role = UserRole.student,
  String email = 'aziza@example.com',
}) async {
  final session = await service.signUp(email: email, password: 'secret123');
  await service.selectRole(
    session: session!,
    role: role,
    phone: role == UserRole.landlord ? '+998901234567' : null,
  );
  final container = ProviderContainer(
    overrides: [authServiceProvider.overrideWithValue(service)],
  );
  addTearDown(container.dispose);
  await container
      .read(authSessionProvider.notifier)
      .signIn(email: email, password: 'secret123');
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

String _fieldText(WidgetTester tester, String key) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text;

void main() {
  testWidgets('the name starts from the email and cannot be empty', (
    tester,
  ) async {
    final service = FakeAuthService();
    final container = await _signedIn(service);
    await _pump(tester, container, '/profile-setup');

    expect(_fieldText(tester, 'profile_name_field'), 'aziza');

    await tester.enterText(find.byKey(const Key('profile_name_field')), '');
    await _tap(tester, 'profile_setup_continue_button');

    expect(find.text('Name is required.'), findsOneWidget);
    expect(service.displayNameFor('aziza@example.com'), 'aziza');
  });

  testWidgets('a student saves a new name and opens Explore', (tester) async {
    final service = FakeAuthService();
    final container = await _signedIn(service);
    await _pump(tester, container, '/profile-setup');

    await tester.enterText(
      find.byKey(const Key('profile_name_field')),
      ' Aziza Karimova ',
    );
    await _tap(tester, 'profile_setup_continue_button');

    expect(service.displayNameFor('aziza@example.com'), 'Aziza Karimova');
    expect(service.phoneFor('aziza@example.com'), isNull);
    expect(find.text('Explore rooms'), findsOneWidget);
  });

  testWidgets('a landlord keeps their phone and opens their profile', (
    tester,
  ) async {
    final service = FakeAuthService();
    final container = await _signedIn(
      service,
      role: UserRole.landlord,
      email: 'ali@example.com',
    );
    await _pump(tester, container, '/profile-setup');

    await tester.enterText(
      find.byKey(const Key('profile_name_field')),
      'Ali Valiev',
    );
    await _tap(tester, 'profile_setup_continue_button');

    expect(service.displayNameFor('ali@example.com'), 'Ali Valiev');
    expect(service.phoneFor('ali@example.com'), '+998901234567');
    expect(find.byKey(const Key('new_landlord_welcome')), findsOneWidget);
  });

  testWidgets('a backend failure while saving shows the reason', (
    tester,
  ) async {
    final service = FakeAuthService();
    final container = await _signedIn(service);
    await _pump(tester, container, '/profile-setup');

    service.failWith = AuthFailureReason.network;
    await _tap(tester, 'profile_setup_continue_button');

    expect(
      find.text(
        'Could not reach the server. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Explore rooms'), findsNothing);
  });

  testWidgets('a profile that cannot load offers to try again', (tester) async {
    final service = FakeAuthService();
    final container = await _signedIn(service);
    service.failWith = AuthFailureReason.network;
    await _pump(tester, container, '/profile-setup');

    expect(find.byKey(const Key('profile_load_error')), findsOneWidget);

    service.failWith = null;
    await _tap(tester, 'profile_retry_button');

    expect(find.byKey(const Key('profile_name_field')), findsOneWidget);
  });

  testWidgets('signed out, it explains and offers to sign in', (tester) async {
    final container = ProviderContainer(
      overrides: [authServiceProvider.overrideWithValue(FakeAuthService())],
    );
    addTearDown(container.dispose);
    await _pump(tester, container, '/profile-setup');

    expect(find.byKey(const Key('account_signed_out_notice')), findsOneWidget);
    expect(find.byKey(const Key('profile_name_field')), findsNothing);

    await _tap(tester, 'signed_out_sign_in_button');

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('the form starts at the top of a tall screen', (tester) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = await _signedIn(FakeAuthService());
    await _pump(tester, container, '/profile-setup');

    final top = tester.getTopLeft(find.text('What should we call you?'));
    expect(top.dy, lessThan(150));
  });
}
