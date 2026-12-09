import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/listing_details/listing_details_screen.dart';

void main() {
  testWidgets('shows the selected listing details', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ListingDetailsScreen(listingId: 'listing_1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Room details'), findsOneWidget);
    expect(
      find.text('Bright 2-Room Apartment Near Campus Route'),
      findsOneWidget,
    );
    expect(find.text('Buyuk Ipak Yuli street, block 42'), findsOneWidget);
    expect(find.text('4 560 000 UZS / month'), findsOneWidget);
    expect(find.text('Students welcome'), findsOneWidget);
  });

  testWidgets('shows a not-found state for an unknown listing ID', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ListingDetailsScreen(listingId: 'missing')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('This listing could not be found.'), findsOneWidget);
  });
}
