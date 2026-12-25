import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/data/landlord_feedback_repository.dart';

const _student = AuthSession(
  userId: 'reviewing-student',
  email: 'student@example.test',
  role: UserRole.student,
  roleSelected: true,
  accessToken: 'student-token',
);

class _StudentSessionNotifier extends AuthSessionNotifier {
  @override
  AuthSession? build() => _student;
}

class _LandlordSessionNotifier extends AuthSessionNotifier {
  @override
  AuthSession? build() => const AuthSession(
    userId: 'landlord_1',
    email: 'landlord@example.test',
    role: UserRole.landlord,
    roleSelected: true,
    accessToken: 'landlord-token',
  );
}

Future<void> _pumpRoute(
  WidgetTester tester,
  String location, {
  UserRole? role,
  LandlordFeedbackRepository? repository,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = App.createAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  final overrides = [
    if (role == UserRole.student)
      authSessionProvider.overrideWith(_StudentSessionNotifier.new),
    if (role == UserRole.landlord)
      authSessionProvider.overrideWith(_LandlordSessionNotifier.new),
    if (repository != null)
      landlordFeedbackRepositoryProvider.overrideWithValue(repository),
  ];
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: App(router: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('landlord routes', () {
    testWidgets('active listings exclude unavailable rows and open details', (
      tester,
    ) async {
      await _pumpRoute(tester, '/landlord/landlord_1/listings');

      expect(find.text('Active listings'), findsOneWidget);
      expect(
        find.text('Bright 2-Room Apartment Near Campus Route'),
        findsOneWidget,
      );
      expect(find.text('Shared 3-Room Apartment for Roommates'), findsNothing);

      await tester.tap(find.text('Bright 2-Room Apartment Near Campus Route'));
      await tester.pumpAndSettle();
      expect(find.text('Room details'), findsOneWidget);
    });

    testWidgets('landlord with no available listing sees empty state', (
      tester,
    ) async {
      await _pumpRoute(tester, '/landlord/landlord_3/listings');

      expect(
        find.byKey(const Key('landlord_active_listings_empty')),
        findsOneWidget,
      );
    });

    testWidgets('trust explanation uses the deterministic posting rule', (
      tester,
    ) async {
      await _pumpRoute(tester, '/landlord/landlord_1/trust');

      expect(find.text('About the trust indicator'), findsOneWidget);
      expect(find.text('Likely owner'), findsOneWidget);
      expect(find.textContaining('2 active postings'), findsOneWidget);
      expect(find.textContaining('Three or fewer'), findsOneWidget);
      expect(find.byKey(const Key('trust_safety_disclaimer')), findsOneWidget);
    });

    testWidgets('empty review list is explicit', (tester) async {
      await _pumpRoute(tester, '/landlord/landlord_1/reviews');

      expect(find.byKey(const Key('landlord_reviews_empty')), findsOneWidget);
      expect(find.text('No student reviews yet.'), findsOneWidget);
    });

    testWidgets('profile rating and count come from visible reviews', (
      tester,
    ) async {
      final repository = LandlordFeedbackRepository();
      await repository.submitReview(
        session: _student,
        landlordId: 'landlord_1',
        rating: 3,
        text: 'First review.',
      );
      await repository.submitReview(
        session: const AuthSession(
          userId: 'another-student',
          email: 'another@example.test',
          role: UserRole.student,
          roleSelected: true,
          accessToken: 'another-token',
        ),
        landlordId: 'landlord_1',
        rating: 4,
        text: 'Second review.',
      );

      await _pumpRoute(tester, '/landlord/landlord_1', repository: repository);

      expect(find.text('3.5'), findsOneWidget);
      expect(find.text('2 student reviews'), findsOneWidget);
    });

    testWidgets('review form rejects empty input and submits a valid review', (
      tester,
    ) async {
      final repository = LandlordFeedbackRepository();
      await _pumpRoute(
        tester,
        '/landlord/landlord_1/reviews/new',
        role: UserRole.student,
        repository: repository,
      );

      await tester.tap(find.byKey(const Key('submit_landlord_review_button')));
      await tester.pumpAndSettle();
      expect(find.text('Choose a rating from 1 to 5.'), findsOneWidget);
      expect(find.text('Review text is required.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('review_star_5')));
      await tester.enterText(
        find.byKey(const Key('landlord_review_text_field')),
        'Clear communication and accurate listing details.',
      );
      await tester.tap(find.byKey(const Key('submit_landlord_review_button')));
      await tester.pumpAndSettle();

      expect(find.text('Student reviews'), findsOneWidget);
      expect(
        find.text('Clear communication and accurate listing details.'),
        findsOneWidget,
      );
      expect(find.text('Student'), findsOneWidget);
    });

    test(
      'review repository rejects invalid and duplicate submissions',
      () async {
        final repository = LandlordFeedbackRepository();

        await expectLater(
          repository.submitReview(
            session: _student,
            landlordId: 'landlord_1',
            rating: 0,
            text: 'Helpful',
          ),
          throwsA(isA<LandlordFeedbackException>()),
        );
        await expectLater(
          repository.submitReview(
            session: _student,
            landlordId: 'landlord_1',
            rating: 5,
            text: '   ',
          ),
          throwsA(isA<LandlordFeedbackException>()),
        );
        await expectLater(
          repository.submitReview(
            session: _student,
            landlordId: _student.userId,
            rating: 5,
            text: 'Self review',
          ),
          throwsA(isA<LandlordFeedbackException>()),
        );

        await repository.submitReview(
          session: _student,
          landlordId: 'landlord_1',
          rating: 4,
          text: 'Helpful',
        );
        await expectLater(
          repository.submitReview(
            session: _student,
            landlordId: 'landlord_1',
            rating: 3,
            text: 'Second review',
          ),
          throwsA(
            isA<LandlordFeedbackException>().having(
              (error) => error.message,
              'message',
              'You have already reviewed this landlord.',
            ),
          ),
        );
      },
    );

    test('local report repository prevents duplicate reports', () async {
      final repository = LandlordFeedbackRepository();

      await repository.submitReport(
        session: _student,
        listingId: 'listing-1',
        reason: 'Possible scam',
        details: 'First report.',
      );

      await expectLater(
        repository.submitReport(
          session: _student,
          listingId: 'listing-1',
          reason: 'Other',
          details: 'Second report.',
        ),
        throwsA(
          isA<LandlordFeedbackException>().having(
            (error) => error.message,
            'message',
            'You have already reported this listing.',
          ),
        ),
      );
    });

    testWidgets(
      'report submission confirms status and shows only own reports',
      (tester) async {
        final repository = LandlordFeedbackRepository();
        await _pumpRoute(
          tester,
          '/listings/listing_1/report',
          role: UserRole.student,
          repository: repository,
        );

        await tester.tap(find.byKey(const Key('submit_listing_report_button')));
        await tester.pumpAndSettle();
        expect(find.text('Choose a reason.'), findsOneWidget);

        await tester.tap(find.byKey(const Key('report_reason_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Possible scam').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('report_details_field')),
          'The contact details appear to be copied.',
        );
        await tester.tap(find.byKey(const Key('submit_listing_report_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('report_confirmation')), findsOneWidget);
        expect(
          find.text('Report submitted. Current status: Pending.'),
          findsOneWidget,
        );
        expect(find.text('Status: pending'), findsOneWidget);

        final secondReporter = AuthSession(
          userId: 'different-student',
          email: 'other@example.test',
          role: UserRole.student,
          roleSelected: true,
          accessToken: 'other-token',
        );
        final ownReports = await repository.getMyReports(session: _student);
        final otherReports = await repository.getMyReports(
          session: secondReporter,
        );
        expect(ownReports, hasLength(1));
        expect(ownReports.single.status, 'pending');
        expect(otherReports, isEmpty);
      },
    );

    testWidgets('existing report disables resubmission', (tester) async {
      final repository = LandlordFeedbackRepository();
      await repository.submitReport(
        session: _student,
        listingId: 'listing_1',
        reason: 'Possible scam',
        details: 'Existing report.',
      );

      await _pumpRoute(
        tester,
        '/listings/listing_1/report',
        role: UserRole.student,
        repository: repository,
      );

      expect(find.byKey(const Key('existing_report_notice')), findsOneWidget);
      expect(find.text('Already reported'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('submit_listing_report_button')),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('report route blocks landlord accounts', (tester) async {
      await _pumpRoute(
        tester,
        '/listings/listing_1/report',
        role: UserRole.landlord,
      );

      expect(
        find.text('Only signed-in students can report listings.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('submit_listing_report_button')),
        findsNothing,
      );
    });
  });
}
