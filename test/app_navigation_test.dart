import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:real_landlords_for_students/app.dart';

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
  testWidgets('welcome opens Explore and listing details opens the profile', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.text('Browse rooms'));
    await tester.pumpAndSettle();
    expect(find.text('Explore rooms'), findsOneWidget);

    await tester.tap(find.text('Bright 2-Room Apartment Near Campus Route'));
    await tester.pumpAndSettle();

    expect(find.text('Room details'), findsOneWidget);
    expect(find.text('Buyuk Ipak Yuli street, block 42'), findsOneWidget);
    expect(find.text('Students welcome'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View landlord profile'));
    await tester.tap(find.text('View landlord profile'));
    await tester.pumpAndSettle();

    expect(find.text('Landlord profile'), findsOneWidget);
    expect(find.text('Azizbek Karimov'), findsOneWidget);
  });

  testWidgets('unknown listing ID shows a not-found state', (tester) async {
    await _pumpApp(tester, initialLocation: '/listings/missing');

    expect(find.text('This listing could not be found.'), findsOneWidget);
  });

  testWidgets('valid form submission opens an editable preview', (
    tester,
  ) async {
    await _pumpApp(tester, initialLocation: '/listings/new');

    await tester.enterText(
      find.byKey(const Key('listing_address_field')),
      'St. Movarounnahr, 24',
    );
    await tester.enterText(
      find.byKey(const Key('listing_rent_field')),
      '3500000',
    );
    await tester.enterText(
      find.byKey(const Key('listing_description_field')),
      'Quiet apartment near the university.',
    );
    await tester.ensureVisible(find.byKey(const Key('submit_listing_button')));
    await tester.tap(find.byKey(const Key('submit_listing_button')));
    await tester.pumpAndSettle();

    expect(find.text('Preview room'), findsOneWidget);
    expect(find.text('St. Movarounnahr, 24'), findsOneWidget);
    expect(
      find.text('Preview only. This room has not been saved or published.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Edit listing'));
    await tester.pumpAndSettle();
    expect(find.text('Post a room'), findsOneWidget);
    expect(find.text('St. Movarounnahr, 24'), findsOneWidget);
  });
}
