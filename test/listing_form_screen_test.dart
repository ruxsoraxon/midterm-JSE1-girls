import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:real_landlords_for_students/listing_form/create_listing_form_screen.dart';
import 'package:real_landlords_for_students/listing_form/listing_form_data.dart';

Future<void> _enterField(WidgetTester tester, String key, String text) {
  return tester.enterText(find.byKey(Key(key)), text);
}

Future<void> _tapSubmit(WidgetTester tester) async {
  final submitButton = find.byKey(const Key('submit_listing_button'));
  await tester.ensureVisible(submitButton);
  await tester.tap(submitButton);
  await tester.pump();
}

void main() {
  testWidgets('Shows required errors when submitted empty', (tester) async {
    ListingFormData? submitted;

    await tester.pumpWidget(
      MaterialApp(
        home: CreateListingFormScreen(onSubmitted: (data) => submitted = data),
      ),
    );

    await _tapSubmit(tester);

    expect(submitted, isNull);
    expect(find.text('Address is required.'), findsOneWidget);
    expect(find.text('Monthly rent is required.'), findsOneWidget);
    expect(find.text('Description is required.'), findsOneWidget);
  });

  testWidgets('Rejects text and negative numbers as rent', (tester) async {
    ListingFormData? submitted;

    await tester.pumpWidget(
      MaterialApp(
        home: CreateListingFormScreen(onSubmitted: (data) => submitted = data),
      ),
    );

    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '-100');
    await _enterField(
      tester,
      'listing_description_field',
      '2 rooms, 2 students, 1.75M each',
    );

    await _tapSubmit(tester);

    expect(submitted, isNull);
    expect(
      find.text('Enter the rent in UZS: digits (3500000) or millions (3.5M).'),
      findsOneWidget,
    );
  });

  testWidgets('Submits with the default audience and reads 3.5M as UZS', (
    tester,
  ) async {
    ListingFormData? submitted;

    await tester.pumpWidget(
      MaterialApp(
        home: CreateListingFormScreen(onSubmitted: (data) => submitted = data),
      ),
    );

    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3.5M');
    await _enterField(
      tester,
      'listing_description_field',
      '2 rooms, 2 students, 1.75M each',
    );

    await _tapSubmit(tester);

    expect(submitted, isNotNull);
    expect(submitted!.address, 'St. Movarounnahr, 24');
    expect(submitted!.monthlyRentUzs, 3500000);
    expect(submitted!.audience, ListingFormAudience.studentsWelcome);
    expect(submitted!.description, '2 rooms, 2 students, 1.75M each');
    expect(
      find.text('Room at "St. Movarounnahr, 24" is ready to submit.'),
      findsOneWidget,
    );
  });

  testWidgets('Submits the audience chosen in the dropdown', (tester) async {
    ListingFormData? submitted;

    await tester.pumpWidget(
      MaterialApp(
        home: CreateListingFormScreen(onSubmitted: (data) => submitted = data),
      ),
    );

    await _enterField(
      tester,
      'listing_address_field',
      'St. Abdulla Kadiri, 31',
    );
    await _enterField(tester, 'listing_rent_field', '2800000');
    await _enterField(
      tester,
      'listing_description_field',
      'Quiet room for one student near the metro.',
    );

    final audienceField = find.byKey(const Key('listing_audience_field'));
    await tester.ensureVisible(audienceField);
    await tester.tap(audienceField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Girls').last);
    await tester.pumpAndSettle();

    await _tapSubmit(tester);

    expect(submitted, isNotNull);
    expect(submitted!.monthlyRentUzs, 2800000);
    expect(submitted!.audience, ListingFormAudience.girls);
  });
}
