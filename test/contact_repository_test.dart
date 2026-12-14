import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/data/contact_repository.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';

void main() {
  const config = SupabaseConfig(
    url: 'https://project.example',
    publishableKey: 'sb_publishable_test',
  );
  const session = AuthSession(
    userId: 'student-1',
    email: 'student@newuu.uz',
    role: UserRole.student,
    roleSelected: true,
    accessToken: 'student-access-token',
  );

  test('loads persisted viewing requests for the signed-in student', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/rest/v1/viewing_requests');
      expect(request.url.queryParameters['student_id'], 'eq.student-1');
      expect(request.url.queryParameters['order'], 'created_at.desc');
      expect(request.headers['Authorization'], 'Bearer student-access-token');
      return http.Response(
        jsonEncode([
          {
            'id': 'request-1',
            'listing_id': 'listing-1',
            'student_name': 'Aziza',
            'preferred_time': 'Saturday after 3 pm',
            'created_at': '2026-12-14T10:00:00Z',
            'profiles': {'phone': '+998 90 123 45 67'},
            'listings': {'landlord_id': 'landlord-1'},
          },
        ]),
        200,
      );
    });
    final repository = ContactRepository(
      config: config,
      httpClientFactory: () => client,
    );

    final requests = await repository.getViewingRequests(session: session);

    expect(requests, hasLength(1));
    expect(requests.single.id, 'request-1');
    expect(requests.single.listingId, 'listing-1');
    expect(requests.single.landlordId, 'landlord-1');
    expect(requests.single.studentName, 'Aziza');
    expect(requests.single.phone, '+998 90 123 45 67');
    expect(requests.single.preferredTime, 'Saturday after 3 pm');
    expect(requests.single.createdAt, DateTime.utc(2026, 12, 14, 10));
  });

  test('submits the viewing name and preferred time to Supabase', () async {
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        expect(request.url.path, '/rest/v1/profiles');
        return http.Response(
          jsonEncode([
            {'phone': '+998 90 123 45 67'},
          ]),
          200,
        );
      }

      expect(request.method, 'POST');
      expect(request.url.path, '/rest/v1/viewing_requests');
      expect(jsonDecode(request.body), {
        'listing_id': 'listing-1',
        'student_id': 'student-1',
        'student_name': 'Aziza',
        'preferred_time': 'Saturday after 3 pm',
      });
      return http.Response('', 201);
    });
    final repository = ContactRepository(
      config: config,
      httpClientFactory: () => client,
    );

    await repository.submitViewingRequest(
      session: session,
      listingId: 'listing-1',
      landlordId: 'landlord-1',
      studentName: ' Aziza ',
      preferredTime: ' Saturday after 3 pm ',
    );
  });
}
