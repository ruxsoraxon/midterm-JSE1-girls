import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';
import 'package:real_landlords_for_students/models/listing.dart';

void main() {
  const config = SupabaseConfig(
    url: 'https://project.example',
    publishableKey: 'sb_publishable_test',
  );

  test('loads public listing rows and maps database field names', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/rest/v1/public_listings');
      expect(request.headers['apikey'], config.publishableKey);
      expect(
        request.headers['Authorization'],
        'Bearer ${config.publishableKey}',
      );
      return http.Response(
        jsonEncode([
          {
            'id': '00000000-0000-0000-0000-000000000001',
            'landlord_id': '00000000-0000-0000-0000-000000000002',
            'title': 'Student room',
            'description': 'Quiet room',
            'district': 'Yunusobod',
            'address': 'Amir Temur Avenue',
            'monthly_rent_uzs': 2500000,
            'room_count': 1,
            'property_type': 'Private Room',
            'amenities': ['Wi-Fi'],
            'is_available': true,
            'latitude': 41.34,
            'longitude': 69.28,
            'audience': 'girls',
            'created_at': '2026-12-01T10:00:00Z',
          },
        ]),
        200,
      );
    });

    final repository = SupabaseListingRepository(
      SupabaseRestClient(config: config, client: client),
    );

    final listings = await repository.getListings();

    expect(listings, hasLength(1));
    expect(listings.single.monthlyRentUzs, 2500000);
    expect(listings.single.forWhom.name, 'girls');
    expect(listings.single.latitude, 41.34);
    expect(listings.single.address, 'Amir Temur Avenue');
  });

  test('maps the database students_welcome audience value', () {
    final listing = Listing.fromMap({
      'id': 'listing-1',
      'landlord_id': 'landlord-1',
      'title': 'Student room',
      'district': 'Yunusobod',
      'monthly_rent_uzs': 2500000,
      'room_count': 1,
      'created_at': '2026-12-01T10:00:00Z',
      'audience': 'students_welcome',
    });

    expect(listing.forWhom.name, 'studentsWelcome');
  });

  test('queries listing detail by ID and returns null for no match', () async {
    final client = MockClient((request) async {
      expect(request.url.queryParameters['id'], 'eq.missing-id');
      return http.Response('[]', 200);
    });
    final repository = SupabaseListingRepository(
      SupabaseRestClient(config: config, client: client),
    );

    expect(await repository.getListingById('missing-id'), isNull);
  });

  test('maps active campus rows with embedded university names', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/rest/v1/university_campuses');
      expect(request.url.queryParameters['is_active'], 'eq.true');
      return http.Response(
        jsonEncode([
          {
            'id': 'campus-1',
            'university_id': 'university-1',
            'name': 'Main campus',
            'address': 'Tashkent',
            'latitude': 41.3,
            'longitude': 69.2,
            'universities': {'name': 'Example University'},
          },
        ]),
        200,
      );
    });
    final repository = SupabaseListingRepository(
      SupabaseRestClient(config: config, client: client),
    );

    final campuses = await repository.getActiveCampuses();

    expect(campuses.single.universityName, 'Example University');
    expect(campuses.single.latitude, 41.3);
  });

  test('loads public landlord profile by UUID', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/rest/v1/public_landlord_profiles');
      expect(
        request.url.queryParameters['id'],
        'eq.30000000-0000-0000-0000-000000000001',
      );
      return http.Response(
        jsonEncode([
          {
            'id': '30000000-0000-0000-0000-000000000001',
            'display_name': 'Hosted Landlord',
            'avatar_path': null,
            'is_verified': true,
            'created_at': '2026-12-01T10:00:00Z',
          },
        ]),
        200,
      );
    });
    final repository = SupabaseListingRepository(
      SupabaseRestClient(config: config, client: client),
    );

    final landlord = await repository.getLandlordProfile(
      '30000000-0000-0000-0000-000000000001',
    );

    expect(landlord, isNotNull);
    expect(landlord!.name, 'Hosted Landlord');
    expect(landlord.isVerified, isTrue);
  });

  test('surfaces REST authorization and server errors', () async {
    final client = MockClient(
      (request) async => http.Response('policy denied', 401),
    );
    final repository = SupabaseListingRepository(
      SupabaseRestClient(config: config, client: client),
    );

    await expectLater(
      repository.getListings(),
      throwsA(
        isA<SupabaseRestException>()
            .having((error) => error.statusCode, 'statusCode', 401)
            .having((error) => error.message, 'message', 'policy denied'),
      ),
    );
  });
}
