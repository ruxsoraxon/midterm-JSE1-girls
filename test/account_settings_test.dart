import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';

const _email = 'aziza@example.com';

Future<ProviderContainer> _signedIn(
  FakeAuthService service, {
  UserRole role = UserRole.student,
  String? phone,
}) async {
  final session = await service.signUp(email: _email, password: 'secret123');
  await service.selectRole(session: session!, role: role, phone: phone);
  final container = ProviderContainer(
    overrides: [authServiceProvider.overrideWithValue(service)],
  );
  addTearDown(container.dispose);
  await container
      .read(authSessionProvider.notifier)
      .signIn(email: _email, password: 'secret123');
  return container;
}

Future<void> _pump(WidgetTester tester, ProviderContainer container) async {
  final router = App.createAppRouter(initialLocation: '/account');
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

Future<void> _enter(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(Key(key)), text);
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
  group('saved profile data', () {
    testWidgets('shows the email, name, phone and a read-only role', (
      tester,
    ) async {
      final service = FakeAuthService();
      final container = await _signedIn(service, phone: null);
      await container
          .read(authSessionProvider.notifier)
          .updateProfile(displayName: 'Aziza K', phone: '+998901234567');
      await _pump(tester, container);

      expect(find.text(_email), findsOneWidget);
      expect(_fieldText(tester, 'settings_name_field'), 'Aziza K');
      expect(_fieldText(tester, 'settings_phone_field'), '+998901234567');
      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Your role cannot be changed here.'), findsOneWidget);
      // Only the name and the phone can be edited, never the role.
      expect(find.byType(TextFormField), findsNWidgets(2));
    });

    testWidgets('a landlord sees the Landlord role', (tester) async {
      final service = FakeAuthService();
      final container = await _signedIn(
        service,
        role: UserRole.landlord,
        phone: '+998901234567',
      );
      await _pump(tester, container);

      expect(find.text('Landlord'), findsOneWidget);
      expect(_fieldText(tester, 'settings_phone_field'), '+998901234567');
    });

    testWidgets('the phone is described as not verified', (tester) async {
      final container = await _signedIn(FakeAuthService());
      await _pump(tester, container);

      expect(find.textContaining('Not verified'), findsOneWidget);
    });

    testWidgets('the form starts at the top of a tall screen', (tester) async {
      tester.view.physicalSize = const Size(400, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final container = await _signedIn(FakeAuthService());
      await _pump(tester, container);

      final top = tester.getTopLeft(
        find.byKey(const Key('settings_email_value')),
      );
      expect(top.dy, lessThan(150));
    });
  });

  group('validation', () {
    testWidgets('the name is required and nothing is saved without it', (
      tester,
    ) async {
      final service = FakeAuthService();
      final container = await _signedIn(service);
      await _pump(tester, container);

      await _enter(tester, 'settings_name_field', '');
      await _tap(tester, 'settings_save_button');

      expect(find.text('Name is required.'), findsOneWidget);
      expect(find.byKey(const Key('settings_saved_text')), findsNothing);
      expect(service.displayNameFor(_email), 'aziza');
    });

    testWidgets('rejects phones that are not supported Uzbekistan numbers', (
      tester,
    ) async {
      final service = FakeAuthService();
      final container = await _signedIn(service);
      await _pump(tester, container);

      for (final bad in ['+90 532 123 45 67', '8 90 123 45 67', '12345']) {
        await _enter(tester, 'settings_phone_field', bad);
        await _tap(tester, 'settings_save_button');

        expect(
          find.textContaining('Enter an Uzbekistan number'),
          findsOneWidget,
          reason: bad,
        );
        expect(service.phoneFor(_email), isNull, reason: bad);
      }
    });

    testWidgets('a landlord cannot clear the phone', (tester) async {
      final service = FakeAuthService();
      final container = await _signedIn(
        service,
        role: UserRole.landlord,
        phone: '+998901234567',
      );
      await _pump(tester, container);

      await _enter(tester, 'settings_phone_field', '');
      await _tap(tester, 'settings_save_button');

      expect(
        find.text('Phone number is required for landlords.'),
        findsOneWidget,
      );
      expect(service.phoneFor(_email), '+998901234567');
    });
  });

  group('saving', () {
    testWidgets('accepted phone formats are saved as +998 and nine digits', (
      tester,
    ) async {
      final service = FakeAuthService();
      final container = await _signedIn(service);
      await _pump(tester, container);

      const cases = {
        '+998 91 111 22 33': '+998911112233',
        '998 93 222 33 44': '+998932223344',
        '00998 94 333 44 55': '+998943334455',
        '95 444 55 66': '+998954445566',
        '(97) 555-66-77': '+998975556677',
      };
      for (final entry in cases.entries) {
        await _enter(tester, 'settings_phone_field', entry.key);
        await _tap(tester, 'settings_save_button');

        expect(service.phoneFor(_email), entry.value, reason: entry.key);
        expect(
          _fieldText(tester, 'settings_phone_field'),
          entry.value,
          reason: entry.key,
        );
        expect(find.byKey(const Key('settings_saved_text')), findsOneWidget);
      }
    });

    testWidgets('the name is trimmed and saved', (tester) async {
      final service = FakeAuthService();
      final container = await _signedIn(service);
      await _pump(tester, container);

      await _enter(tester, 'settings_name_field', '  Aziza Karimova  ');
      await _tap(tester, 'settings_save_button');

      expect(service.displayNameFor(_email), 'Aziza Karimova');
      expect(_fieldText(tester, 'settings_name_field'), 'Aziza Karimova');
      expect(find.text('Changes saved.'), findsOneWidget);
    });

    testWidgets('a student can clear the phone', (tester) async {
      final service = FakeAuthService();
      final container = await _signedIn(service);
      await container
          .read(authSessionProvider.notifier)
          .updateProfile(displayName: 'aziza', phone: '+998901234567');
      await _pump(tester, container);

      await _enter(tester, 'settings_phone_field', '');
      await _tap(tester, 'settings_save_button');

      expect(service.phoneFor(_email), isNull);
      expect(find.text('Changes saved.'), findsOneWidget);
    });

    testWidgets('editing again hides the saved message', (tester) async {
      final container = await _signedIn(FakeAuthService());
      await _pump(tester, container);

      await _tap(tester, 'settings_save_button');
      expect(find.text('Changes saved.'), findsOneWidget);

      await _enter(tester, 'settings_name_field', 'Aziza K');
      await tester.pump();

      expect(find.text('Changes saved.'), findsNothing);
    });
  });

  group('provider errors', () {
    testWidgets('a failed save shows the reason and keeps the old data', (
      tester,
    ) async {
      final service = FakeAuthService();
      final container = await _signedIn(service);
      await _pump(tester, container);

      service.failWith = AuthFailureReason.network;
      await _enter(tester, 'settings_name_field', 'Someone Else');
      await _tap(tester, 'settings_save_button');

      expect(
        find.text(
          'Could not reach the server. Check your connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('settings_saved_text')), findsNothing);
      expect(service.displayNameFor(_email), 'aziza');
    });

    testWidgets('a profile that cannot load offers to try again', (
      tester,
    ) async {
      final service = FakeAuthService();
      final container = await _signedIn(service);
      service.failWith = AuthFailureReason.network;
      await _pump(tester, container);

      expect(find.byKey(const Key('settings_load_error')), findsOneWidget);

      service.failWith = null;
      await _tap(tester, 'settings_retry_button');

      expect(find.byKey(const Key('settings_name_field')), findsOneWidget);
    });
  });

  group('signed out and sign-out', () {
    testWidgets('signed out, it explains and offers to sign in', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(FakeAuthService())],
      );
      addTearDown(container.dispose);
      await _pump(tester, container);

      expect(
        find.byKey(const Key('account_signed_out_notice')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('settings_name_field')), findsNothing);

      await _tap(tester, 'signed_out_sign_in_button');

      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('cancelling the sign-out dialog keeps the person signed in', (
      tester,
    ) async {
      final container = await _signedIn(FakeAuthService());
      await _pump(tester, container);

      await _tap(tester, 'settings_sign_out_button');
      expect(find.byKey(const Key('sign_out_dialog')), findsOneWidget);

      await _tap(tester, 'sign_out_cancel');

      expect(find.byKey(const Key('sign_out_dialog')), findsNothing);
      expect(container.read(authSessionProvider), isNotNull);
      expect(find.text('Account settings'), findsOneWidget);
    });

    testWidgets('confirming sign-out ends the session and opens Welcome', (
      tester,
    ) async {
      final container = await _signedIn(FakeAuthService());
      await _pump(tester, container);

      await _tap(tester, 'settings_sign_out_button');
      await _tap(tester, 'sign_out_confirm');

      expect(container.read(authSessionProvider), isNull);
      expect(find.byKey(const Key('welcome_sign_in_button')), findsOneWidget);
      expect(find.text('Account settings'), findsNothing);
    });
  });
}
