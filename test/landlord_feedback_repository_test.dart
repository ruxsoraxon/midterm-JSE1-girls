import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/data/landlord_feedback_repository.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';

const _config = SupabaseConfig(
  url: 'https://project.example',
  publishableKey: 'sb_publishable_test',
);

const _student = AuthSession(
  userId: 'student-1',
  email: 'student@example.test',
  role: UserRole.student,
  roleSelected: true,
  accessToken: 'student-access-token',
);

void main() {
  test('reads public reviews without exposing student identifiers', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/rest/v1/public_landlord_reviews');
      expect(request.url.queryParameters['landlord_id'], 'eq.landlord-1');
      expect(
        request.url.queryParameters['select'],
        'id,landlord_id,author_name,rating,review_text,created_at',
      );
      expect(request.headers['Authorization'], 'Bearer student-access-token');
      return http.Response(
        jsonEncode([
          {
            'id': 'review-1',
            'landlord_id': 'landlord-1',
            'author_name': 'Aziza',
            'rating': 5,
            'review_text': 'Helpful and clear.',
            'created_at': '2026-12-20T12:00:00Z',
          },
        ]),
        200,
      );
    });
    final repository = LandlordFeedbackRepository(
      config: _config,
      httpClientFactory: () => client,
    );

    final reviews = await repository.getReviews(
      landlordId: 'landlord-1',
      session: _student,
    );

    expect(reviews, hasLength(1));
    expect(reviews.single.authorName, 'Aziza');
    expect(reviews.single.rating, 5);
    expect(reviews.single.text, 'Helpful and clear.');
  });

  test('writes only review fields accepted by the student policy', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/rest/v1/landlord_reviews');
      expect(request.headers['Authorization'], 'Bearer student-access-token');
      expect(jsonDecode(request.body), {
        'landlord_id': 'landlord-1',
        'rating': 4,
        'review_text': 'Clear communication.',
      });
      return http.Response('', 201);
    });
    final repository = LandlordFeedbackRepository(
      config: _config,
      httpClientFactory: () => client,
    );

    await repository.submitReview(
      session: _student,
      landlordId: 'landlord-1',
      rating: 4,
      text: ' Clear communication. ',
    );
  });

  test('maps a unique violation to a duplicate-review message', () async {
    final client = MockClient(
      (request) async =>
          http.Response('{"code":"23505","message":"duplicate key"}', 409),
    );
    final repository = LandlordFeedbackRepository(
      config: _config,
      httpClientFactory: () => client,
    );

    await expectLater(
      repository.submitReview(
        session: _student,
        landlordId: 'landlord-1',
        rating: 4,
        text: 'Already reviewed.',
      ),
      throwsA(
        isA<LandlordFeedbackException>().having(
          (error) => error.message,
          'message',
          'You have already reviewed this landlord.',
        ),
      ),
    );
  });

  test(
    'submits a private report and scopes status reads to the reporter',
    () async {
      var requestNumber = 0;
      final client = MockClient((request) async {
        requestNumber++;
        expect(request.headers['Authorization'], 'Bearer student-access-token');
        if (request.method == 'POST') {
          expect(request.url.path, '/rest/v1/listing_reports');
          expect(jsonDecode(request.body), {
            'listing_id': 'listing-1',
            'reason': 'Possible scam',
            'details': 'Copied contact details.',
          });
          return http.Response('', 201);
        }

        expect(request.url.path, '/rest/v1/listing_reports');
        expect(request.url.queryParameters['reporter_id'], 'eq.student-1');
        if (request.url.queryParameters['select'] == 'id') {
          expect(request.url.queryParameters['listing_id'], 'eq.listing-1');
          return http.Response('[]', 200);
        }
        expect(request.url.queryParameters['select'], contains('status'));
        return http.Response(
          jsonEncode([
            {
              'id': 'report-1',
              'listing_id': 'listing-1',
              'reason': 'Possible scam',
              'details': 'Copied contact details.',
              'status': 'pending',
              'created_at': '2026-12-20T12:00:00Z',
            },
          ]),
          200,
        );
      });
      final repository = LandlordFeedbackRepository(
        config: _config,
        httpClientFactory: () => client,
      );

      await repository.submitReport(
        session: _student,
        listingId: 'listing-1',
        reason: 'Possible scam',
        details: 'Copied contact details.',
      );
      final reports = await repository.getMyReports(session: _student);

      expect(requestNumber, 3);
      expect(reports.single.status, 'pending');
      expect(reports.single.listingId, 'listing-1');
    },
  );

  test('handles network and duplicate failures clearly', () async {
    final duplicateClient = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode([
            {'id': 'report-1'},
          ]),
          200,
        );
      }
      return http.Response('', 409);
    });
    final duplicateRepository = LandlordFeedbackRepository(
      config: _config,
      httpClientFactory: () => duplicateClient,
    );

    await expectLater(
      duplicateRepository.submitReport(
        session: _student,
        listingId: 'listing-1',
        reason: 'Possible scam',
        details: '',
      ),
      throwsA(
        isA<LandlordFeedbackException>().having(
          (error) => error.message,
          'message',
          'You have already reported this listing.',
        ),
      ),
    );

    final networkClient = MockClient(
      (request) async =>
          throw http.ClientException('The network is unavailable'),
    );
    final networkRepository = LandlordFeedbackRepository(
      config: _config,
      httpClientFactory: () => networkClient,
    );

    await expectLater(
      networkRepository.submitReview(
        session: _student,
        landlordId: 'landlord-1',
        rating: 4,
        text: 'Network test.',
      ),
      throwsA(
        isA<LandlordFeedbackException>().having(
          (error) => error.message,
          'message',
          'Could not submit the review. Check your connection and try again.',
        ),
      ),
    );
  });
}
