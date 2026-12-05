import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:real_landlords_for_students/listing_form/create_listing_form_screen.dart';
import 'package:real_landlords_for_students/listing_form/listing_form_data.dart';

Future<void> _pumpForm(
  WidgetTester tester, {
  ValueChanged<ListingFormData>? onSubmitted,
}) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(home: CreateListingFormScreen(onSubmitted: onSubmitted)),
  );
  await tester.pumpAndSettle();
}

Future<void> _enterField(WidgetTester tester, String key, String text) async {
  final field = find.byKey(Key(key));
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
}

Future<void> _chooseOption(
  WidgetTester tester,
  String key,
  String label,
) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _fillCoreDetails(WidgetTester tester) async {
  await _enterField(
    tester,
    'listing_title_field',
    'Bright room near Chilonzor',
  );
  await _enterField(tester, 'listing_district_field', 'Chilonzor');
  await _enterField(tester, 'listing_rooms_field', '2');
  await _chooseOption(tester, 'listing_property_type_field', 'Apartment');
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

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _tapSubmit(tester);

    expect(submitted, isNull);
    expect(find.text('Title is required.'), findsOneWidget);
    expect(find.text('Address is required.'), findsOneWidget);
    expect(find.text('District is required.'), findsOneWidget);
    expect(find.text('Choose a property type.'), findsOneWidget);
    expect(find.text('Number of rooms is required.'), findsOneWidget);
    expect(find.text('Monthly rent is required.'), findsOneWidget);
    expect(find.text('Description is required.'), findsOneWidget);
  });

  testWidgets('Rejects text and negative numbers as rent', (tester) async {
    ListingFormData? submitted;

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _fillCoreDetails(tester);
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

  testWidgets('Rejects a room count outside 1 to 10', (tester) async {
    ListingFormData? submitted;

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_rooms_field', '11');
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3500000');
    await _enterField(
      tester,
      'listing_description_field',
      '2 rooms, 2 students, 1.75M each',
    );

    await _tapSubmit(tester);

    expect(submitted, isNull);
    expect(
      find.text('Enter a number of rooms between 1 and 10.'),
      findsOneWidget,
    );
  });

  testWidgets('Submits every field with the default audience', (tester) async {
    ListingFormData? submitted;

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3.5M');
    await _enterField(
      tester,
      'listing_description_field',
      '2 rooms, 2 students, 1.75M each',
    );

    await _tapSubmit(tester);

    expect(submitted, isNotNull);
    expect(submitted!.title, 'Bright room near Chilonzor');
    expect(submitted!.district, 'Chilonzor');
    expect(submitted!.address, 'St. Movarounnahr, 24');
    expect(submitted!.propertyType, 'Apartment');
    expect(submitted!.roomCount, 2);
    expect(submitted!.monthlyRentUzs, 3500000);
    expect(submitted!.audience, ListingFormAudience.studentsWelcome);
    expect(submitted!.description, '2 rooms, 2 students, 1.75M each');
    expect(
      find.text('Room at "St. Movarounnahr, 24" is ready to submit.'),
      findsNothing,
    );
  });

  testWidgets('Submits the audience chosen in the dropdown', (tester) async {
    ListingFormData? submitted;

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _fillCoreDetails(tester);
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
    await _chooseOption(tester, 'listing_audience_field', 'Girls');

    await _tapSubmit(tester);

    expect(submitted, isNotNull);
    expect(submitted!.monthlyRentUzs, 2800000);
    expect(submitted!.audience, ListingFormAudience.girls);
  });

  testWidgets('Shows a snackbar when no callback is provided', (tester) async {
    await _pumpForm(tester);
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3500000');
    await _enterField(
      tester,
      'listing_description_field',
      'Quiet apartment near the university.',
    );

    await _tapSubmit(tester);

    expect(
      find.text('Room at "St. Movarounnahr, 24" is ready to submit.'),
      findsOneWidget,
    );
  });
}
