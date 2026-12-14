import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/data/contact_repository.dart';
import 'package:real_landlords_for_students/viewing_requests/viewing_request_validators.dart';

const _listingTitle = 'Bright 2-Room Apartment Near Campus Route';

AuthSession _studentSession() => const AuthSession(
  userId: 'viewing-request-test-student',
  email: 'student@newuu.uz',
  role: UserRole.student,
  roleSelected: true,
  accessToken: 'test-token',
);

class _SignedInSessionNotifier extends AuthSessionNotifier {
  @override
  AuthSession? build() => _studentSession();
}

Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  String initialLocation = '/',
}) async {
  final router = App.createAppRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(child: App(router: router)));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  group('ViewingRequestValidators', () {
    test('name, phone and time are required', () {
      expect(ViewingRequestValidators.validateName('  '), 'Name is required.');
      expect(
        ViewingRequestValidators.validatePhone(null),
        'Phone number is required.',
      );
      expect(
        ViewingRequestValidators.validatePreferredTime(''),
        'Preferred time is required.',
      );
    });

    test('phone rejects letters and accepts common formats', () {
      expect(ViewingRequestValidators.validatePhone('abc'), isNotNull);
      expect(
        ViewingRequestValidators.validatePhone('+998 90 123 45 67'),
        isNull,
      );
      expect(ViewingRequestValidators.validatePhone('901234567'), isNull);
    });
  });

  testWidgets('empty request list tells the student what to do next', (
    tester,
  ) async {
    await _pumpApp(tester, initialLocation: '/viewing-requests');

    expect(find.text('My viewing requests'), findsOneWidget);
    expect(find.byKey(const Key('viewing_requests_empty')), findsOneWidget);
    expect(find.text('No viewing requests yet'), findsOneWidget);
    expect(find.text('Browse rooms'), findsOneWidget);
  });

  testWidgets('listing action opens the contact workflow', (tester) async {
    await _pumpApp(tester, initialLocation: '/listings/listing_1');

    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('request_viewing_button'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('Contact landlord'), findsOneWidget);
    expect(find.byKey(const Key('contact_sign_in_button')), findsOneWidget);
  });

  testWidgets('request submitted from contact screen appears in the list', (
    tester,
  ) async {
    final repository = ContactRepository();
    final session = _studentSession();
    await repository.saveStudentProfilePhone(
      session: session,
      phone: '+998 90 123 45 67',
    );

    final router = App.createAppRouter(
      initialLocation: '/listings/listing_1/contact',
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authSessionProvider.overrideWith(_SignedInSessionNotifier.new),
          contactRepositoryProvider.overrideWithValue(repository),
        ],
        child: App(router: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('contact_viewing_name_field')),
      'Aziza',
    );
    await tester.enterText(
      find.byKey(const Key('contact_viewing_time_field')),
      'Saturday after 3 pm',
    );
    final button = find.byKey(const Key('contact_submit_viewing_button'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(
      find.text('Viewing request sent for "$_listingTitle".'),
      findsOneWidget,
    );
    expect(find.text('My viewing requests'), findsOneWidget);
    expect(find.text(_listingTitle), findsOneWidget);
    expect(find.text('Preferred time: Saturday after 3 pm'), findsOneWidget);
    expect(find.text('Name: Aziza'), findsOneWidget);
    expect(find.text('Phone: +998 90 123 45 67'), findsOneWidget);
  });
}
