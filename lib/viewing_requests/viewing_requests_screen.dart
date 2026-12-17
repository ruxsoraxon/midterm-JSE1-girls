import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/listing_repository.dart';
import 'viewing_request.dart';
import 'viewing_request_providers.dart';

class ViewingRequestsScreen extends ConsumerWidget {
  const ViewingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(viewingRequestsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My viewing requests')),
      body: SafeArea(
        top: false,
        child: requests.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load your viewing requests.'),
                TextButton(
                  onPressed: () => ref.invalidate(viewingRequestsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (items) => items.isEmpty
              ? const _EmptyRequests()
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _RequestCard(request: items[index]),
                ),
        ),
      ),
    );
  }
}

class _EmptyRequests extends StatelessWidget {
  const _EmptyRequests();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      key: const Key('viewing_requests_empty'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_available_outlined,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text('No viewing requests yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Open a room you like and tap "Request a viewing" '
              'to ask the landlord to show it to you.',
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('browse_rooms_button'),
              onPressed: () => context.goNamed('explore'),
              icon: const Icon(Icons.search),
              label: const Text('Browse rooms'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends ConsumerWidget {
  const _RequestCard({required this.request});

  final ViewingRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final listingState = ref.watch(loadListingByIdProvider(request.listingId));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            listingState.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, stackTrace) => Text(
                'Could not load the listing for this request.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              data: (listing) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing?.title ?? 'Listing no longer available',
                    style: theme.textTheme.titleMedium,
                  ),
                  if (listing != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${listing.district} · ${listing.address}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text('Preferred time: ${request.preferredTime}'),
            const SizedBox(height: 4),
            Text('Name: ${request.studentName}'),
            const SizedBox(height: 4),
            Text('Phone: ${request.phone}'),
            if (listingState case AsyncData(value: final listing?)) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => context.pushNamed(
                    'listing-details',
                    pathParameters: {'id': listing.id},
                  ),
                  child: const Text('View room'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
