import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/viewing_requests/viewing_request_validators.dart';

const _listingTitle = 'Bright 2-Room Apartment Near Campus Route';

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

Future<void> _fillForm(
  WidgetTester tester, {
  String name = 'Aziza',
  String phone = '+998 90 123 45 67',
  String time = 'Saturday after 3 pm',
}) async {
  await tester.enterText(find.byKey(const Key('viewing_name_field')), name);
  await tester.enterText(find.byKey(const Key('viewing_phone_field')), phone);
  await tester.enterText(find.byKey(const Key('viewing_time_field')), time);
}

Future<void> _tapSend(WidgetTester tester) async {
  final button = find.byKey(const Key('submit_viewing_button'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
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

  testWidgets('a listing opens the viewing request form', (tester) async {
    await _pumpApp(tester, initialLocation: '/listings/listing_1');

    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('request_viewing_button'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('submit_viewing_button')), findsOneWidget);
    expect(find.text(_listingTitle), findsOneWidget);
  });

  testWidgets('invalid submission shows errors and saves nothing', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      initialLocation: '/listings/listing_1/viewing-request',
    );

    await _tapSend(tester);

    expect(find.text('Name is required.'), findsOneWidget);
    expect(find.text('Phone number is required.'), findsOneWidget);
    expect(find.text('Preferred time is required.'), findsOneWidget);
    expect(find.byKey(const Key('submit_viewing_button')), findsOneWidget);
    expect(find.text('My viewing requests'), findsNothing);
  });

  testWidgets('rejects an invalid phone number', (tester) async {
    await _pumpApp(
      tester,
      initialLocation: '/listings/listing_1/viewing-request',
    );

    await _fillForm(tester, phone: 'abc');
    await _tapSend(tester);

    expect(
      find.text('Enter a valid phone number, e.g. +998 90 123 45 67.'),
      findsOneWidget,
    );
    expect(find.text('My viewing requests'), findsNothing);
  });

  testWidgets('valid submission confirms and lists the request', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      initialLocation: '/listings/listing_1/viewing-request',
    );

    await _fillForm(tester);
    await _tapSend(tester);

    expect(
      find.text('Viewing request sent for "$_listingTitle".'),
      findsOneWidget,
    );
    expect(find.text('My viewing requests'), findsOneWidget);
    expect(find.text('No viewing requests yet'), findsNothing);
    expect(find.text(_listingTitle), findsOneWidget);
    expect(find.text('Preferred time: Saturday after 3 pm'), findsOneWidget);
    expect(find.text('Name: Aziza'), findsOneWidget);
    expect(find.text('Phone: +998 90 123 45 67'), findsOneWidget);
  });

  testWidgets('unknown listing ID shows a not-found state', (tester) async {
    await _pumpApp(
      tester,
      initialLocation: '/listings/missing/viewing-request',
    );

    expect(find.text('This listing could not be found.'), findsOneWidget);
    expect(find.byKey(const Key('submit_viewing_button')), findsNothing);
  });
}
