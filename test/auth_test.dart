import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/auth_validators.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';

Future<GoRouter> _pumpApp(
  WidgetTester tester,
  FakeAuthService service, {
  String initialLocation = '/',
}) async {
  final router = App.createAppRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authServiceProvider.overrideWithValue(service)],
      child: App(router: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(Key(key)), text);
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _signUp(
  WidgetTester tester, {
  String email = 'aziza@example.com',
  String password = 'secret123',
}) async {
  await _enter(tester, 'auth_email_field', email);
  await _enter(tester, 'auth_password_field', password);
  await _enter(tester, 'auth_confirm_password_field', password);
  await _tap(tester, 'auth_submit_button');
}

void main() {
  group('AuthValidators', () {
    test('email must be present and well formed', () {
      expect(AuthValidators.validateEmail(' '), 'Email is required.');
      expect(AuthValidators.validateEmail('aziza'), isNotNull);
      expect(AuthValidators.validateEmail('aziza@example.com'), isNull);
    });

    test('new passwords need 8 characters and must match', () {
      expect(AuthValidators.validateNewPassword('short'), isNotNull);
      expect(AuthValidators.validateNewPassword('longenough'), isNull);
      expect(
        AuthValidators.validateConfirmPassword('other', 'longenough'),
        'Passwords do not match.',
      );
    });

    test('accepts Uzbekistan phone formats and normalizes them', () {
      const inputs = [
        '+998 90 123 45 67',
        '+998901234567',
        '998 90 123 45 67',
        '998901234567',
        '00998 90 123 45 67',
        '90 123 45 67',
        '901234567',
        '(90) 123-45-67',
        '+998 (90) 123-45-67',
      ];
      for (final input in inputs) {
        expect(AuthValidators.validatePhone(input), isNull, reason: input);
        expect(
          AuthValidators.normalizePhone(input),
          '+998901234567',
          reason: input,
        );
      }
    });

    test('rejects numbers that are not supported Uzbekistan numbers', () {
      const inputs = [
        '',
        'abc',
        '12345',
        '+90 532 123 45 67',
        '+998 90 123 45',
        '+998 90 123 45 678',
        '8 90 123 45 67',
        '090 123 45 67',
        '+998 10 123 45 67',
      ];
      for (final input in inputs) {
        expect(AuthValidators.validatePhone(input), isNotNull, reason: input);
      }
    });
  });

  group('sign up', () {
    testWidgets('shows required-field errors without calling the service', (
      tester,
    ) async {
      final service = FakeAuthService();
      await _pumpApp(tester, service, initialLocation: '/sign-up');

      await _tap(tester, 'auth_submit_button');

      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(find.text('Please confirm your password.'), findsOneWidget);
      expect(find.text('Choose your role'), findsNothing);
    });

    testWidgets('does not ask for a phone number', (tester) async {
      await _pumpApp(tester, FakeAuthService(), initialLocation: '/sign-up');

      expect(find.textContaining('Phone'), findsNothing);
    });

    testWidgets('shows an error when the email is already registered', (
      tester,
    ) async {
      final service = FakeAuthService();
      await service.signUp(email: 'aziza@example.com', password: 'secret123');
      await _pumpApp(tester, service, initialLocation: '/sign-up');

      await _signUp(tester);

      expect(
        find.text(
          'An account with this email already exists. Try signing in instead.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows a backend failure message', (tester) async {
      final service = FakeAuthService()..failWith = AuthFailureReason.network;
      await _pumpApp(tester, service, initialLocation: '/sign-up');

      await _signUp(tester);

      expect(
        find.text(
          'Could not reach the server. Check your connection and try again.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('asks the user to confirm their email when required', (
      tester,
    ) async {
      final service = FakeAuthService(requireEmailConfirmation: true);
      await _pumpApp(tester, service, initialLocation: '/sign-up');

      await _signUp(tester);

      expect(find.byKey(const Key('sign_up_check_email')), findsOneWidget);
      expect(find.textContaining('aziza@example.com'), findsOneWidget);
    });
  });

  group('sign in', () {
    testWidgets('shows required-field errors', (tester) async {
      await _pumpApp(tester, FakeAuthService(), initialLocation: '/sign-in');

      await _tap(tester, 'auth_submit_button');

      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
    });

    testWidgets('shows an error for wrong credentials', (tester) async {
      final service = FakeAuthService();
      await service.signUp(email: 'aziza@example.com', password: 'secret123');
      await _pumpApp(tester, service, initialLocation: '/sign-in');

      await _enter(tester, 'auth_email_field', 'aziza@example.com');
      await _enter(tester, 'auth_password_field', 'wrong-password');
      await _tap(tester, 'auth_submit_button');

      expect(find.text('Incorrect email or password.'), findsOneWidget);
      expect(find.text('Explore rooms'), findsNothing);
    });

    testWidgets('a student signs in and lands on Explore', (tester) async {
      final service = FakeAuthService();
      final session = await service.signUp(
        email: 'aziza@example.com',
        password: 'secret123',
      );
      await service.selectRole(session: session!, role: UserRole.student);
      await _pumpApp(tester, service, initialLocation: '/sign-in');

      await _enter(tester, 'auth_email_field', 'aziza@example.com');
      await _enter(tester, 'auth_password_field', 'secret123');
      await _tap(tester, 'auth_submit_button');

      expect(find.text('Explore rooms'), findsOneWidget);
    });

    testWidgets('a landlord signs in and opens their own profile by ID', (
      tester,
    ) async {
      final service = FakeAuthService();
      final session = await service.signUp(
        email: 'ali@example.com',
        password: 'secret123',
      );
      await service.selectRole(
        session: session!,
        role: UserRole.landlord,
        phone: '+998 90 123 45 67',
      );
      await _pumpApp(tester, service, initialLocation: '/sign-in');

      await _enter(tester, 'auth_email_field', 'ali@example.com');
      await _enter(tester, 'auth_password_field', 'secret123');
      await _tap(tester, 'auth_submit_button');

      expect(find.text('Landlord profile'), findsOneWidget);
      expect(find.byKey(const Key('new_landlord_welcome')), findsOneWidget);
      expect(find.textContaining('Likely owner'), findsOneWidget);
    });
  });

  group('role selection', () {
    testWidgets('requires choosing a role', (tester) async {
      final service = FakeAuthService();
      await _pumpApp(tester, service, initialLocation: '/sign-up');
      await _signUp(tester);

      await _tap(tester, 'role_continue_button');

      expect(
        find.text('Choose student or landlord to continue.'),
        findsOneWidget,
      );
    });

    testWidgets('a student is not asked for a phone and goes to Explore', (
      tester,
    ) async {
      final service = FakeAuthService();
      await _pumpApp(tester, service, initialLocation: '/sign-up');
      await _signUp(tester);

      await _tap(tester, 'role_student_card');
      expect(find.byKey(const Key('role_phone_field')), findsNothing);
      await _tap(tester, 'role_continue_button');
      await _tap(tester, 'profile_setup_continue_button');

      expect(find.text('Explore rooms'), findsOneWidget);
    });

    testWidgets('a landlord must give a phone, then reaches their profile', (
      tester,
    ) async {
      final service = FakeAuthService();
      await _pumpApp(tester, service, initialLocation: '/sign-up');
      await _signUp(tester);

      await _tap(tester, 'role_landlord_card');
      await _tap(tester, 'role_continue_button');
      expect(
        find.text('Phone number is required for landlords.'),
        findsOneWidget,
      );

      await _enter(tester, 'role_phone_field', '90 123 45 67');
      await _tap(tester, 'role_continue_button');
      await _tap(tester, 'profile_setup_continue_button');
      expect(find.text('Landlord profile'), findsOneWidget);
      expect(find.byKey(const Key('new_landlord_welcome')), findsOneWidget);
      expect(service.phoneFor('aziza@example.com'), '+998901234567');
    });

    testWidgets('shows a backend failure when saving the role fails', (
      tester,
    ) async {
      final service = FakeAuthService();
      await _pumpApp(tester, service, initialLocation: '/sign-up');
      await _signUp(tester);

      service.failWith = AuthFailureReason.unknown;
      await _tap(tester, 'role_student_card');
      await _tap(tester, 'role_continue_button');

      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
    });
  });

  group('welcome entry points', () {
    testWidgets('signed out shows browse, sign in and create account', (
      tester,
    ) async {
      await _pumpApp(tester, FakeAuthService());

      expect(find.text('Browse rooms'), findsOneWidget);
      expect(find.byKey(const Key('welcome_sign_in_button')), findsOneWidget);
      expect(find.byKey(const Key('welcome_sign_up_button')), findsOneWidget);
      expect(find.text('Post a room'), findsNothing);
    });

    testWidgets('a student sees student entry points only', (tester) async {
      final service = FakeAuthService();
      final session = await service.signUp(
        email: 'aziza@example.com',
        password: 'secret123',
      );
      await service.selectRole(session: session!, role: UserRole.student);
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);
      await container
          .read(authSessionProvider.notifier)
          .signIn(email: 'aziza@example.com', password: 'secret123');

      final router = App.createAppRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: App(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('welcome_requests_button')), findsOneWidget);
      expect(find.text('Post a room'), findsNothing);
    });

    testWidgets('a landlord sees landlord entry points and can sign out', (
      tester,
    ) async {
      final service = FakeAuthService();
      final session = await service.signUp(
        email: 'ali@example.com',
        password: 'secret123',
      );
      await service.selectRole(
        session: session!,
        role: UserRole.landlord,
        phone: '+998 90 123 45 67',
      );
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);
      await container
          .read(authSessionProvider.notifier)
          .signIn(email: 'ali@example.com', password: 'secret123');

      final router = App.createAppRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: App(router: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('welcome_post_room_button')), findsOneWidget);
      expect(find.byKey(const Key('welcome_requests_button')), findsNothing);

      await _tap(tester, 'welcome_sign_out_button');

      expect(find.byKey(const Key('welcome_sign_in_button')), findsOneWidget);
      expect(find.byKey(const Key('welcome_post_room_button')), findsNothing);
    });
  });
  group('navigation and account menu', () {
    Future<ProviderContainer> signedIn(
      FakeAuthService service,
      String email, {
      bool chooseRole = true,
    }) async {
      final session = await service.signUp(email: email, password: 'secret123');
      if (chooseRole) {
        await service.selectRole(session: session!, role: UserRole.student);
      }
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);
      await container
          .read(authSessionProvider.notifier)
          .signIn(email: email, password: 'secret123');
      return container;
    }

    Future<void> pumpWith(
      WidgetTester tester,
      ProviderContainer container,
      String initialLocation,
    ) async {
      final router = App.createAppRouter(initialLocation: initialLocation);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: App(router: router),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Explore opened from Welcome has a back button to Welcome', (
      tester,
    ) async {
      await _pumpApp(tester, FakeAuthService());

      await tester.tap(find.text('Browse rooms'));
      await tester.pumpAndSettle();
      expect(find.text('Explore rooms'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(
        find.text('Find a room.\nKnow who you rent from.'),
        findsOneWidget,
      );
    });

    testWidgets('Explore after sign-in shows Home, which opens Welcome', (
      tester,
    ) async {
      final container = await signedIn(FakeAuthService(), 'a@example.com');
      await pumpWith(tester, container, '/explore');

      await _tap(tester, 'explore_home_button');

      expect(
        find.text('Find a room.\nKnow who you rent from.'),
        findsOneWidget,
      );
      expect(find.text('Signed in as a@example.com'), findsOneWidget);
    });

    testWidgets('the Explore menu signs the person out', (tester) async {
      final container = await signedIn(FakeAuthService(), 'a@example.com');
      await pumpWith(tester, container, '/explore');

      await _tap(tester, 'account_menu_button');
      await _tap(tester, 'menu_sign_out_item');

      expect(container.read(authSessionProvider), isNull);

      await _tap(tester, 'account_menu_button');
      expect(find.byKey(const Key('menu_sign_in_item')), findsOneWidget);
    });

    testWidgets('the role screen can switch to a different account', (
      tester,
    ) async {
      await _pumpApp(tester, FakeAuthService(), initialLocation: '/sign-up');
      await _signUp(tester);

      await _tap(tester, 'role_switch_account_button');

      expect(find.text('Join Real Landlords'), findsOneWidget);
    });

    testWidgets(
      'Welcome asks a signed-in person without a role to choose one',
      (tester) async {
        final container = await signedIn(
          FakeAuthService(),
          'a@example.com',
          chooseRole: false,
        );
        await pumpWith(tester, container, '/');

        expect(
          find.byKey(const Key('welcome_choose_role_button')),
          findsOneWidget,
        );
        expect(find.text('Post a room'), findsNothing);
      },
    );
  });

  testWidgets(
    'after confirming their email, a new landlord finishes the role step',
    (tester) async {
      final service = FakeAuthService(requireEmailConfirmation: true);
      await _pumpApp(tester, service, initialLocation: '/sign-up');

      await _signUp(tester);
      expect(find.byKey(const Key('sign_up_check_email')), findsOneWidget);

      service.confirmEmail('aziza@example.com');
      await _tap(tester, 'auth_go_to_sign_in_button');
      await _enter(tester, 'auth_email_field', 'aziza@example.com');
      await _enter(tester, 'auth_password_field', 'secret123');
      await _tap(tester, 'auth_submit_button');

      expect(find.text('Choose your role'), findsOneWidget);

      await _tap(tester, 'role_landlord_card');
      await _enter(tester, 'role_phone_field', '90 123 45 67');
      await _tap(tester, 'role_continue_button');
      await _tap(tester, 'profile_setup_continue_button');
      expect(find.byKey(const Key('new_landlord_welcome')), findsOneWidget);
    },
  );

  group('password visibility', () {
    bool obscured(WidgetTester tester, String fieldKey) => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byKey(Key(fieldKey)),
            matching: find.byType(EditableText),
          ),
        )
        .obscureText;

    testWidgets('the sign-in password can be shown and hidden', (tester) async {
      await _pumpApp(tester, FakeAuthService(), initialLocation: '/sign-in');
      expect(obscured(tester, 'auth_password_field'), isTrue);

      await _tap(tester, 'auth_password_visibility_toggle');
      expect(obscured(tester, 'auth_password_field'), isFalse);

      await _tap(tester, 'auth_password_visibility_toggle');
      expect(obscured(tester, 'auth_password_field'), isTrue);
    });

    testWidgets('sign-up password and confirmation toggle separately', (
      tester,
    ) async {
      await _pumpApp(tester, FakeAuthService(), initialLocation: '/sign-up');

      await _tap(tester, 'auth_confirm_visibility_toggle');

      expect(obscured(tester, 'auth_confirm_password_field'), isFalse);
      expect(obscured(tester, 'auth_password_field'), isTrue);

      await _tap(tester, 'auth_password_visibility_toggle');
      expect(obscured(tester, 'auth_password_field'), isFalse);
    });
  });
}
