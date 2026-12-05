import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/listing_form/listing_form_data.dart';
import 'package:real_landlords_for_students/listing_form/listing_preview_screen.dart';

void main() {
  testWidgets('shows the submitted form data as an unpublished preview', (
    tester,
  ) async {
    const data = ListingFormData(
      title: 'Bright room near Chilonzor',
      district: 'Chilonzor',
      address: 'St. Movarounnahr, 24',
      propertyType: 'Apartment',
      roomCount: 2,
      monthlyRentUzs: 3500000,
      audience: ListingFormAudience.girls,
      description: 'Quiet apartment near the university.',
    );

    await tester.pumpWidget(
      const MaterialApp(home: ListingPreviewScreen(data: data)),
    );

    expect(find.text('Preview room'), findsOneWidget);
    expect(find.text('Bright room near Chilonzor'), findsOneWidget);
    expect(find.text('Chilonzor · Apartment'), findsOneWidget);
    expect(find.text('St. Movarounnahr, 24'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3 500 000 UZS / month'), findsOneWidget);
    expect(find.text('Girls'), findsOneWidget);
    expect(find.text('Quiet apartment near the university.'), findsOneWidget);
    expect(
      find.text('Preview only. This room has not been saved or published.'),
      findsOneWidget,
    );
  });

  testWidgets('shows a helpful message without preview data', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ListingPreviewScreen()));

    expect(
      find.text('Preview unavailable. Submit the form to see a preview.'),
      findsOneWidget,
    );
  });
}
