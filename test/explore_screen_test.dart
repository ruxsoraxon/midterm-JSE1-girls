import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:real_landlords_for_students/explore/explore_screen.dart';

Future<void> _pumpExplore(WidgetTester tester) {
  return tester.pumpWidget(
    const ProviderScope(child: MaterialApp(home: ExploreScreen())),
  );
}

void main() {
  testWidgets('Search shows only the matching listings', (tester) async {
    await _pumpExplore(tester);
    await tester.pumpAndSettle();

    expect(find.text('Private Room in Shared Student Flat'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('explore_search_field')),
      'chilonzor',
    );
    await tester.pumpAndSettle();

    expect(find.text('Cozy 1-Room Flat Near Metro & Shops'), findsOneWidget);
    expect(find.text('Private Room in Shared Student Flat'), findsNothing);
  });

  testWidgets('Search with no match shows the empty state', (tester) async {
    await _pumpExplore(tester);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('explore_search_field')),
      'zzzz',
    );
    await tester.pumpAndSettle();

    expect(find.text('No listings match "zzzz"'), findsOneWidget);
  });
}
