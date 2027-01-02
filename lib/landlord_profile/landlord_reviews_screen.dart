import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../data/landlord_feedback_repository.dart';

class LandlordReviewsScreen extends ConsumerWidget {
  const LandlordReviewsScreen({super.key, required this.landlordId});

  final String landlordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(landlordReviewsProvider(landlordId));
    final session = ref.watch(authSessionProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Student reviews')),
      body: reviews.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load reviews.'),
              TextButton(
                onPressed: () =>
                    ref.invalidate(landlordReviewsProvider(landlordId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (items) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (items.isEmpty)
              const Padding(
                key: Key('landlord_reviews_empty'),
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No student reviews yet.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final review in items) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                review.authorName,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Text('${review.rating} / 5 ★'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(_dateLabel(review.createdAt)),
                        const SizedBox(height: 8),
                        Text(review.text),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            if (session?.role == UserRole.student &&
                session?.roleSelected == true &&
                session?.userId != landlordId)
              FilledButton.icon(
                key: const Key('write_landlord_review_button'),
                onPressed: () => context.pushNamed(
                  'write-landlord-review',
                  pathParameters: {'id': landlordId},
                ),
                icon: const Icon(Icons.rate_review_outlined),
                label: const Text('Write a review'),
              ),
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'A review is student feedback; it does not confirm a rental '
                'or completed viewing.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _dateLabel(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
