import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';

Future<void> _pumpApp(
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

void main() {
  group('forgot password', () {
    testWidgets('requires a valid email and sends nothing without one', (
      tester,
    ) async {
      final service = FakeAuthService();
      await _pumpApp(tester, service, initialLocation: '/forgot-password');

      await _tap(tester, 'forgot_submit_button');
      expect(find.text('Email is required.'), findsOneWidget);

      await _enter(tester, 'forgot_email_field', 'aziza');
      await _tap(tester, 'forgot_submit_button');
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      expect(service.passwordResetRequests, isEmpty);
    });

    testWidgets('asks the backend and shows a neutral success message', (
      tester,
    ) async {
      final service = FakeAuthService();
      await _pumpApp(tester, service, initialLocation: '/forgot-password');

      await _enter(tester, 'forgot_email_field', ' Aziza@Example.com ');
      await _tap(tester, 'forgot_submit_button');

      expect(service.passwordResetRequests, ['aziza@example.com']);
      expect(find.byKey(const Key('forgot_password_sent')), findsOneWidget);
      expect(
        find.textContaining('If an account exists for Aziza@Example.com'),
        findsOneWidget,
      );
    });

    testWidgets('shows a clear error when the email limit is reached', (
      tester,
    ) async {
      final service = FakeAuthService()
        ..failWith = AuthFailureReason.rateLimited;
      await _pumpApp(tester, service, initialLocation: '/forgot-password');

      await _enter(tester, 'forgot_email_field', 'aziza@example.com');
      await _tap(tester, 'forgot_submit_button');

      expect(
        find.text(
          'Too many emails were sent. Please wait a few minutes and try again.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('forgot_password_sent')), findsNothing);
    });

    testWidgets('shows a network failure', (tester) async {
      final service = FakeAuthService()..failWith = AuthFailureReason.network;
      await _pumpApp(tester, service, initialLocation: '/forgot-password');

      await _enter(tester, 'forgot_email_field', 'aziza@example.com');
      await _tap(tester, 'forgot_submit_button');

      expect(
        find.text(
          'Could not reach the server. Check your connection and try again.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the sign-in link opens it with the email already typed', (
      tester,
    ) async {
      await _pumpApp(tester, FakeAuthService(), initialLocation: '/sign-in');

      await _enter(tester, 'auth_email_field', 'aziza@example.com');
      await _tap(tester, 'auth_forgot_password_button');

      expect(find.text('Forgot your password?'), findsOneWidget);
      final field = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('forgot_email_field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(field.controller.text, 'aziza@example.com');
    });

    testWidgets('Back to sign in returns to the sign-in screen', (
      tester,
    ) async {
      await _pumpApp(tester, FakeAuthService(), initialLocation: '/sign-in');

      await _tap(tester, 'auth_forgot_password_button');
      await _tap(tester, 'forgot_cancel_button');

      expect(find.text('Welcome back'), findsOneWidget);
    });
  });

  group('resend confirmation', () {
    testWidgets('the sign-up notice can send the email again', (tester) async {
      final service = FakeAuthService(requireEmailConfirmation: true);
      await _pumpApp(tester, service, initialLocation: '/sign-up');
      await _enter(tester, 'auth_email_field', 'aziza@example.com');
      await _enter(tester, 'auth_password_field', 'secret123');
      await _enter(tester, 'auth_confirm_password_field', 'secret123');
      await _tap(tester, 'auth_submit_button');
      expect(find.byKey(const Key('sign_up_check_email')), findsOneWidget);

      await _tap(tester, 'resend_confirmation_button');

      expect(service.confirmationResends, ['aziza@example.com']);
      expect(
        find.text('Confirmation email sent to aziza@example.com.'),
        findsOneWidget,
      );
    });

    testWidgets('signing in with an unconfirmed email offers to resend it', (
      tester,
    ) async {
      final service = FakeAuthService(requireEmailConfirmation: true);
      await service.signUp(email: 'aziza@example.com', password: 'secret123');
      await _pumpApp(tester, service, initialLocation: '/sign-in');

      expect(find.byKey(const Key('resend_confirmation_button')), findsNothing);

      await _enter(tester, 'auth_email_field', 'aziza@example.com');
      await _enter(tester, 'auth_password_field', 'secret123');
      await _tap(tester, 'auth_submit_button');

      expect(
        find.text(
          'Please confirm your email first. Check your inbox for the link.',
        ),
        findsOneWidget,
      );

      await _tap(tester, 'resend_confirmation_button');
      expect(service.confirmationResends, ['aziza@example.com']);
    });

    testWidgets('a failed resend shows the reason', (tester) async {
      final service = FakeAuthService(requireEmailConfirmation: true);
      await service.signUp(email: 'aziza@example.com', password: 'secret123');
      await _pumpApp(tester, service, initialLocation: '/sign-in');
      await _enter(tester, 'auth_email_field', 'aziza@example.com');
      await _enter(tester, 'auth_password_field', 'secret123');
      await _tap(tester, 'auth_submit_button');

      service.failWith = AuthFailureReason.rateLimited;
      await _tap(tester, 'resend_confirmation_button');

      expect(
        find.text(
          'Too many emails were sent. Please wait a few minutes and try again.',
        ),
        findsOneWidget,
      );
      expect(service.confirmationResends, isEmpty);
    });
  });
}
