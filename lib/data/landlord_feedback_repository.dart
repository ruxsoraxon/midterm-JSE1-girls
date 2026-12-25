import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import 'supabase_listing_repository.dart';

class LandlordReview {
  const LandlordReview({
    required this.id,
    required this.landlordId,
    required this.authorName,
    required this.rating,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String landlordId;
  final String authorName;
  final int rating;
  final String text;
  final DateTime createdAt;

  factory LandlordReview.fromMap(Map<String, dynamic> map) => LandlordReview(
    id: map['id'] as String,
    landlordId: map['landlord_id'] as String,
    authorName: map['author_name'] as String,
    rating: (map['rating'] as num).toInt(),
    text: map['review_text'] as String,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

class ListingReport {
  const ListingReport({
    required this.id,
    required this.listingId,
    required this.reason,
    required this.details,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String listingId;
  final String reason;
  final String details;
  final String status;
  final DateTime createdAt;

  factory ListingReport.fromMap(Map<String, dynamic> map) => ListingReport(
    id: map['id'] as String,
    listingId: map['listing_id'] as String,
    reason: map['reason'] as String,
    details: map['details'] as String? ?? '',
    status: map['status'] as String,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}

class LandlordFeedbackException implements Exception {
  const LandlordFeedbackException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LandlordFeedbackRepository {
  LandlordFeedbackRepository({
    this.config,
    http.Client Function()? httpClientFactory,
  }) : _httpClientFactory = httpClientFactory ?? http.Client.new;

  final SupabaseConfig? config;
  final http.Client Function() _httpClientFactory;
  final Map<String, List<LandlordReview>> _localReviews = {};
  final Map<String, Set<String>> _localReviewers = {};
  final Map<String, List<ListingReport>> _localReports = {};

  SupabaseRestClient _clientFor(String? accessToken) => SupabaseRestClient(
    config: config!,
    client: _httpClientFactory(),
    accessToken: accessToken,
  );

  Future<List<LandlordReview>> getReviews({
    required String landlordId,
    AuthSession? session,
  }) async {
    if (config == null) {
      return List.unmodifiable(_localReviews[landlordId] ?? const []);
    }

    final client = _clientFor(session?.accessToken);
    try {
      final rows = await client.select(
        'public_landlord_reviews',
        columns: 'id,landlord_id,author_name,rating,review_text,created_at',
        filters: {'landlord_id': 'eq.$landlordId'},
        order: 'created_at.desc',
      );
      return rows.map(LandlordReview.fromMap).toList(growable: false);
    } finally {
      client.close();
    }
  }

  Future<void> submitReview({
    required AuthSession session,
    required String landlordId,
    required int rating,
    required String text,
  }) async {
    if (session.role != UserRole.student || !session.roleSelected) {
      throw const LandlordFeedbackException(
        'Only signed-in students can write reviews.',
      );
    }
    if (session.userId == landlordId) {
      throw const LandlordFeedbackException(
        'You cannot review your own landlord account.',
      );
    }
    if (rating < 1 || rating > 5) {
      throw const LandlordFeedbackException('Choose a rating from 1 to 5.');
    }
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      throw const LandlordFeedbackException('Review text is required.');
    }

    if (config == null) {
      final reviews = _localReviews.putIfAbsent(landlordId, () => []);
      final reviewers = _localReviewers.putIfAbsent(landlordId, () => {});
      if (reviewers.contains(session.userId)) {
        throw const LandlordFeedbackException(
          'You have already reviewed this landlord.',
        );
      }
      reviewers.add(session.userId);
      reviews.insert(
        0,
        LandlordReview(
          id: 'review-${DateTime.now().microsecondsSinceEpoch}',
          landlordId: landlordId,
          authorName: 'Student',
          rating: rating,
          text: trimmedText,
          createdAt: DateTime.now(),
        ),
      );
      return;
    }

    final client = _clientFor(session.accessToken);
    try {
      await client.insert(
        'landlord_reviews',
        values: {
          'landlord_id': landlordId,
          'rating': rating,
          'review_text': trimmedText,
        },
      );
    } on SupabaseRestException catch (error) {
      if (error.statusCode == 409) {
        throw const LandlordFeedbackException(
          'You have already reviewed this landlord.',
        );
      }
      throw const LandlordFeedbackException(
        'Could not submit the review. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const LandlordFeedbackException(
        'Could not submit the review. Check your connection and try again.',
      );
    } on FormatException {
      throw const LandlordFeedbackException(
        'The review server returned an invalid response. Please try again.',
      );
    } finally {
      client.close();
    }
  }

  Future<void> submitReport({
    required AuthSession session,
    required String listingId,
    required String reason,
    required String details,
  }) async {
    if (session.role != UserRole.student || !session.roleSelected) {
      throw const LandlordFeedbackException(
        'Only signed-in students can report listings.',
      );
    }
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw const LandlordFeedbackException('Choose a reason for the report.');
    }
    final trimmedDetails = details.trim();

    if (config == null) {
      final reports = _localReports.putIfAbsent(session.userId, () => []);
      if (reports.any((report) => report.listingId == listingId)) {
        throw const LandlordFeedbackException(
          'You have already reported this listing.',
        );
      }
      reports.insert(
        0,
        ListingReport(
          id: 'report-${DateTime.now().microsecondsSinceEpoch}',
          listingId: listingId,
          reason: trimmedReason,
          details: trimmedDetails,
          status: 'pending',
          createdAt: DateTime.now(),
        ),
      );
      return;
    }

    final client = _clientFor(session.accessToken);
    try {
      final existing = await client.select(
        'listing_reports',
        columns: 'id',
        filters: {
          'reporter_id': 'eq.${session.userId}',
          'listing_id': 'eq.$listingId',
        },
      );
      if (existing.isNotEmpty) {
        throw const LandlordFeedbackException(
          'You have already reported this listing.',
        );
      }
      await client.insert(
        'listing_reports',
        values: {
          'listing_id': listingId,
          'reason': trimmedReason,
          'details': trimmedDetails,
        },
      );
    } on SupabaseRestException catch (error) {
      if (error.statusCode == 409 ||
          error.message.contains('23505') ||
          error.message.contains('listing_reports_reporter_listing_unique')) {
        throw const LandlordFeedbackException(
          'You have already reported this listing.',
        );
      }
      throw const LandlordFeedbackException(
        'Could not submit the report. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const LandlordFeedbackException(
        'Could not submit the report. Check your connection and try again.',
      );
    } on FormatException {
      throw const LandlordFeedbackException(
        'The report server returned an invalid response. Please try again.',
      );
    } finally {
      client.close();
    }
  }

  Future<List<ListingReport>> getMyReports({
    required AuthSession session,
  }) async {
    if (session.role != UserRole.student || !session.roleSelected) {
      return const [];
    }
    if (config == null) {
      return List.unmodifiable(_localReports[session.userId] ?? const []);
    }

    final client = _clientFor(session.accessToken);
    try {
      final rows = await client.select(
        'listing_reports',
        columns: 'id,listing_id,reason,details,status,created_at',
        filters: {'reporter_id': 'eq.${session.userId}'},
        order: 'created_at.desc',
      );
      return rows.map(ListingReport.fromMap).toList(growable: false);
    } finally {
      client.close();
    }
  }
}

final landlordFeedbackRepositoryProvider = Provider<LandlordFeedbackRepository>(
  (ref) {
    return LandlordFeedbackRepository(
      config: ref.watch(supabaseConfigProvider),
    );
  },
);

final landlordReviewsProvider =
    FutureProvider.family<List<LandlordReview>, String>((ref, landlordId) {
      final session = ref.watch(authSessionProvider);
      return ref
          .watch(landlordFeedbackRepositoryProvider)
          .getReviews(landlordId: landlordId, session: session);
    });

final myListingReportsProvider = FutureProvider<List<ListingReport>>((
  ref,
) async {
  final session = ref.watch(authSessionProvider);
  if (session == null) return const [];
  return ref
      .watch(landlordFeedbackRepositoryProvider)
      .getMyReports(session: session);
});
