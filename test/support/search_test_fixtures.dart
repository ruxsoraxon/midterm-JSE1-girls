import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:real_landlords_for_students/data/listing_repository.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';
import 'package:real_landlords_for_students/models/listing.dart';

Listing testListing(
  String id, {
  required String title,
  required int rent,
  required DateTime createdAt,
  String district = 'Chilonzor',
  ListingAudience audience = ListingAudience.studentsWelcome,
  double? latitude,
  double? longitude,
}) {
  return Listing(
    id: id,
    landlordId: 'landlord_1',
    title: title,
    description: 'A room for students.',
    district: district,
    address: 'Test street 1',
    monthlyRentUzs: rent,
    roomCount: 1,
    propertyType: 'Apartment',
    amenities: const [],
    photoUrls: const [],
    isAvailable: true,
    createdAt: createdAt,
    latitude: latitude,
    longitude: longitude,
    forWhom: audience,
  );
}

const testCampusA = UniversityCampus(
  id: 'campus_a',
  universityId: 'university_a',
  universityName: 'Campus A University',
  name: 'Campus A University',
  address: 'Tashkent',
  latitude: 41.3160596,
  longitude: 69.2928968,
);

const testCampusB = UniversityCampus(
  id: 'campus_b',
  universityId: 'university_b',
  universityName: 'Campus B University',
  name: 'Campus B University',
  address: 'Tashkent',
  latitude: 41.3284784,
  longitude: 69.4257205,
);

// From campus A: near ≈ 440 m, mid ≈ 2.4 km, far ≈ 11.2 km.
// From campus B: far < 10 m, mid ≈ 8.9 km, near ≈ 11.1 km.
final testListings = [
  testListing(
    'near',
    title: 'Room Near',
    rent: 3000000,
    createdAt: DateTime(2026, 10, 10),
    audience: ListingAudience.girls,
    latitude: 41.3200,
    longitude: 69.2929,
  ),
  testListing(
    'mid',
    title: 'Room Mid',
    rent: 2000000,
    createdAt: DateTime(2026, 10, 20),
    audience: ListingAudience.girls,
    latitude: 41.3246,
    longitude: 69.3191,
  ),
  testListing(
    'far',
    title: 'Room Far',
    rent: 4000000,
    createdAt: DateTime(2026, 10, 30),
    audience: ListingAudience.boys,
    latitude: 41.3285,
    longitude: 69.4257,
  ),
  testListing(
    'none',
    title: 'Room NoGps',
    rent: 1000000,
    createdAt: DateTime(2026, 11, 5),
    district: 'Yunusobod',
  ),
];

ListingRepository testRepository([List<Listing>? listings]) =>
    ListingRepository(
      landlords: const [],
      listings: listings ?? testListings,
      campuses: const [testCampusB, testCampusA],
    );

/// Pumps [router] inside a provider container that uses [testRepository]. Run
/// [setUp] to set the shared search state before the first frame.
Future<ProviderContainer> pumpRouterApp(
  WidgetTester tester,
  GoRouter router, {
  List<Override> overrides = const [],
  void Function(ProviderContainer container)? setUp,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer(
    overrides: [
      listingRepositoryProvider.overrideWithValue(testRepository()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  setUp?.call(container);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await pumpSettled(tester, settle: settle);
  return container;
}

/// Lets the screen finish. Map screens use fixed pumps because tile fade-in
/// animations can keep `pumpAndSettle` waiting.
Future<void> pumpSettled(WidgetTester tester, {bool settle = true}) async {
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<void> tapKey(
  WidgetTester tester,
  String key, {
  bool settle = true,
}) async {
  await tester.tap(find.byKey(Key(key)));
  await pumpSettled(tester, settle: settle);
}

/// The room titles on screen, from top to bottom.
List<String> titlesInOrder(WidgetTester tester) {
  const titles = ['Room Near', 'Room Mid', 'Room Far', 'Room NoGps'];
  final shown = [
    for (final title in titles)
      if (find.text(title).evaluate().isNotEmpty) title,
  ];
  shown.sort(
    (a, b) => tester
        .getTopLeft(find.text(a))
        .dy
        .compareTo(tester.getTopLeft(find.text(b)).dy),
  );
  return shown;
}

/// The text field inside the campus dropdown.
Finder campusField() => find.descendant(
  of: find.byKey(const Key('campus_menu')),
  matching: find.byType(TextField),
);

String campusFieldText(WidgetTester tester) =>
    tester.widget<TextField>(campusField()).controller!.text;

/// Opens the campus dropdown and picks the entry with [label].
Future<void> chooseCampus(WidgetTester tester, String label) async {
  await tester.tap(campusField());
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// A stand-in page for routes a test only navigates to.
GoRoute stubRoute(String path, String name, String text) => GoRoute(
  path: path,
  name: name,
  builder: (context, state) => Scaffold(body: Center(child: Text(text))),
);
