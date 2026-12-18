import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';
import 'package:real_landlords_for_students/landlord_dashboard/listing_draft.dart';
import 'package:real_landlords_for_students/listing_form/listing_form_data.dart';

Future<ProviderContainer> _pumpFlow(
  WidgetTester tester,
  String location, {
  UserRole role = UserRole.landlord,
}) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [authServiceProvider.overrideWithValue(FakeAuthService())],
  );
  addTearDown(container.dispose);
  final notifier = container.read(authSessionProvider.notifier);
  await notifier.signUp(email: 'ali@example.com', password: 'secret123');
  await notifier.selectRole(
    role: role,
    phone: role == UserRole.landlord ? '+998901234567' : null,
  );

  final router = App.createAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: App(router: router),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  final field = find.byKey(Key(key));
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
}

Future<void> _tap(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

const _details = ListingFormData(
  title: 'Bright room near Chilonzor',
  district: 'Chilonzor',
  address: 'St. Movarounnahr, 24',
  propertyType: 'Apartment',
  roomCount: 2,
  monthlyRentUzs: 3500000,
  audience: ListingFormAudience.studentsWelcome,
  description: 'Quiet apartment near the university.',
);

void main() {
  testWidgets('location shows a message for each invalid field', (
    tester,
  ) async {
    await _pumpFlow(tester, '/dashboard/new/location');

    await _tap(tester, 'location_continue_button');

    expect(find.text('Street address is required.'), findsOneWidget);
    expect(find.text('Latitude is required.'), findsOneWidget);
    expect(find.text('Longitude is required.'), findsOneWidget);

    await _enter(tester, 'location_address_field', 'abcd');
    await _enter(tester, 'location_latitude_field', '50');
    await _enter(tester, 'location_longitude_field', '70');
    await _tap(tester, 'location_continue_button');

    expect(
      find.text('Enter a readable street address (at least 5 characters).'),
      findsOneWidget,
    );
    expect(
      find.text('Latitude must be within Tashkent (41.15 to 41.45).'),
      findsOneWidget,
    );
    expect(
      find.text('Longitude must be within Tashkent (69.05 to 69.48).'),
      findsOneWidget,
    );
  });

  testWidgets('a valid location moves on and is kept when going back', (
    tester,
  ) async {
    final container = await _pumpFlow(tester, '/dashboard/new/location');

    await _enter(tester, 'location_address_field', 'St. Movarounnahr, 24');
    await _enter(tester, 'location_latitude_field', '41.3407');
    await _enter(tester, 'location_longitude_field', '69.2878');
    await _tap(tester, 'location_continue_button');

    expect(find.text('Rent and amenities'), findsOneWidget);
    expect(container.read(listingDraftProvider).latitude, 41.3407);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('St. Movarounnahr, 24'), findsOneWidget);
    expect(find.text('41.3407'), findsOneWidget);
    expect(find.text('69.2878'), findsOneWidget);
  });

  testWidgets('rent, amenities and phone are validated before publishing', (
    tester,
  ) async {
    await _pumpFlow(tester, '/dashboard/new/rent');

    await _tap(tester, 'rent_publish_button');

    expect(find.text('Monthly rent in UZS is required.'), findsOneWidget);
    expect(find.text('Phone number is required.'), findsOneWidget);
    expect(find.text('Select at least one amenity.'), findsOneWidget);

    await _enter(tester, 'rent_amount_field', 'abc');
    await _enter(tester, 'rent_phone_field', '12345678');
    await _tap(tester, 'rent_publish_button');

    expect(
      find.text('Enter a valid monthly rent amount in UZS.'),
      findsOneWidget,
    );
    expect(
      find.text('Enter an Uzbekistan phone number, e.g. +998 90 123 45 67.'),
      findsOneWidget,
    );
  });

  testWidgets('publishing saves the listing and clears the draft', (
    tester,
  ) async {
    final container = await _pumpFlow(tester, '/dashboard/new/rent');
    final draft = container.read(listingDraftProvider.notifier);
    draft.saveFormData(_details);
    draft.updateLocation(
      address: 'St. Movarounnahr, 24',
      latitude: 41.3407,
      longitude: 69.2878,
    );

    await _enter(tester, 'rent_amount_field', '3500000');
    await _enter(tester, 'rent_phone_field', '90 123 45 67');
    await _tap(tester, 'amenity_Wi-Fi');
    await _tap(tester, 'rent_publish_button');

    expect(find.text('My listings'), findsWidgets);
    expect(find.text('Bright room near Chilonzor'), findsOneWidget);
    expect(container.read(listingDraftProvider).title, '');
  });

  testWidgets('a student cannot open the landlord flow', (tester) async {
    await _pumpFlow(tester, '/dashboard/new/location', role: UserRole.student);

    expect(find.text('Landlord account required'), findsOneWidget);
    expect(find.byKey(const Key('location_continue_button')), findsNothing);
  });
}
