import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/listing_details/listing_details_screen.dart';
import 'package:real_landlords_for_students/saved/saved_listings_screen.dart';

void main() {
  testWidgets('shows helpful empty state when no listings are saved', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SavedListingsScreen())),
    );

    expect(find.text('No saved listings yet'), findsOneWidget);
    expect(find.textContaining('Browse rooms in Tashkent'), findsOneWidget);
    expect(find.text('Explore listings'), findsOneWidget);
  });

  testWidgets('saves and unsaves a listing from details screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ListingDetailsScreen(listingId: 'listing_1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Save listing'), findsOneWidget);

    await tester.tap(find.byKey(const Key('details_save_button')));
    await tester.pump();

    expect(find.text('Saved'), findsOneWidget);

    await tester.tap(find.byKey(const Key('details_save_button')));
    await tester.pump();

    expect(find.text('Save listing'), findsOneWidget);
  });

  testWidgets(
    'updates saved-list screen live when listing is saved or removed',
    (tester) async {
      final router = App.createAppRouter(initialLocation: '/explore');

      await tester.pumpWidget(ProviderScope(child: App(router: router)));
      await tester.pumpAndSettle();

      // Open a listing from Explore and save it.
      await tester.tap(find.text('Bright 2-Room Apartment Near Campus Route'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('details_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);

      // Navigate to Saved listings screen and verify it appears live.
      router.goNamed('saved');
      await tester.pumpAndSettle();

      expect(
        find.text('Bright 2-Room Apartment Near Campus Route'),
        findsOneWidget,
      );

      // Remove it from saved and verify the empty state reappears.
      await tester.tap(find.byKey(const Key('unsave_listing_listing_1')));
      await tester.pumpAndSettle();

      expect(find.text('No saved listings yet'), findsOneWidget);
    },
  );
}
