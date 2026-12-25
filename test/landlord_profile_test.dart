import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/landlord_profile/landlord_profile_screen.dart';

Future<void> pumpProfile(WidgetTester tester, String landlordId) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(home: LandlordProfileScreen(landlordId: landlordId)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('LandlordProfileScreen', () {
    testWidgets('shows landlord activity and student feedback', (tester) async {
      await pumpProfile(tester, 'landlord_1');
      await tester.pumpAndSettle();

      expect(find.text('Azizbek Karimov'), findsOneWidget);
      expect(find.text('Student feedback'), findsOneWidget);
      expect(find.text('No student reviews yet.'), findsOneWidget);
      expect(find.text('Active postings: 2 of 2'), findsOneWidget);
      expect(
        find.byKey(const Key('all_active_landlord_listings_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('full_trust_explanation_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('all_landlord_reviews_button')),
        findsOneWidget,
      );
    });

    testWidgets('shows the trust badge with a deterministic explanation', (
      tester,
    ) async {
      await pumpProfile(tester, 'landlord_1');

      expect(find.text('Trust indicator'), findsOneWidget);
      expect(find.text('Likely owner'), findsOneWidget);
      expect(
        find.textContaining('This landlord has 2 active postings'),
        findsOneWidget,
      );
      expect(find.textContaining('not an AI judgment'), findsOneWidget);
    });

    testWidgets('shows a message for an unknown landlord', (tester) async {
      await pumpProfile(tester, 'does_not_exist');

      expect(find.text('This landlord could not be found.'), findsOneWidget);
      expect(find.text('Trust indicator'), findsNothing);
    });
  });
}
