import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:real_landlords_for_students/explore/explore_screen.dart';
import 'package:real_landlords_for_students/landlord_profile/landlord_profile_screen.dart';
import 'package:real_landlords_for_students/listing_details/listing_details_screen.dart';
import 'package:real_landlords_for_students/listing_form/create_listing_form_screen.dart';
import 'package:real_landlords_for_students/listing_form/listing_form_data.dart';
import 'package:real_landlords_for_students/listing_form/listing_preview_screen.dart';

Future<void> _pumpWithBottomInset(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(480, 400);
  tester.view.devicePixelRatio = 1;
  tester.view.viewPadding = const FakeViewPadding(bottom: 24);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Builder(
          builder: (context) {
            final mediaQuery = MediaQuery.of(context);
            const bottomInset = EdgeInsets.only(bottom: 24);
            return MediaQuery(
              data: mediaQuery.copyWith(
                padding: bottomInset,
                viewPadding: bottomInset,
              ),
              child: screen,
            );
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _expectScrollAreaAboveBottomInset(WidgetTester tester, Finder scrollable) {
  final bodySafeArea = find.byWidgetPredicate(
    (widget) => widget is SafeArea && !widget.top,
  );
  expect(tester.getRect(bodySafeArea).bottom, 400);
  expect(tester.getRect(scrollable).bottom, lessThanOrEqualTo(376));
}

void main() {
  testWidgets('Explore keeps its list above the system navigation inset', (
    tester,
  ) async {
    await _pumpWithBottomInset(tester, const ExploreScreen());

    _expectScrollAreaAboveBottomInset(tester, find.byType(CustomScrollView));
  });

  testWidgets('listing details keep their content above the bottom inset', (
    tester,
  ) async {
    await _pumpWithBottomInset(
      tester,
      const ListingDetailsScreen(listingId: 'listing_1'),
    );

    _expectScrollAreaAboveBottomInset(tester, find.byType(ListView));
  });

  testWidgets('landlord profile keeps its content above the bottom inset', (
    tester,
  ) async {
    await _pumpWithBottomInset(
      tester,
      const LandlordProfileScreen(landlordId: 'landlord_1'),
    );

    _expectScrollAreaAboveBottomInset(tester, find.byType(ListView));
  });

  testWidgets('listing form keeps its content above the bottom inset', (
    tester,
  ) async {
    await _pumpWithBottomInset(tester, const CreateListingFormScreen());

    _expectScrollAreaAboveBottomInset(
      tester,
      find.byType(SingleChildScrollView),
    );
  });

  testWidgets('listing preview keeps its content above the bottom inset', (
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

    await _pumpWithBottomInset(tester, const ListingPreviewScreen(data: data));

    _expectScrollAreaAboveBottomInset(tester, find.byType(ListView));
  });
}
