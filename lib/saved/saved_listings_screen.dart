import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../explore/listing_card.dart';
import '../models/listing.dart';
import 'saved_providers.dart';

class SavedListingsScreen extends ConsumerWidget {
  const SavedListingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedListings = ref.watch(savedListingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Saved listings')),
      body: SafeArea(
        top: false,
        child: savedListings.isEmpty
            ? _EmptySavedState(
                onExplorePressed: () => context.pushNamed('explore'),
              )
            : _SavedListingsList(
                listings: savedListings,
                onUnsave: (id) =>
                    ref.read(savedListingIdsProvider.notifier).unsave(id),
                onOpenDetails: (id) => context.pushNamed(
                  'listing-details',
                  pathParameters: {'id': id},
                ),
              ),
      ),
    );
  }
}

class _SavedListingsList extends StatelessWidget {
  const _SavedListingsList({
    required this.listings,
    required this.onUnsave,
    required this.onOpenDetails,
  });

  final List<Listing> listings;
  final ValueChanged<String> onUnsave;
  final ValueChanged<String> onOpenDetails;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      itemCount: listings.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final listing = listings[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListingCard(
              listing: listing,
              onTap: () => onOpenDetails(listing.id),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: Key('unsave_listing_${listing.id}'),
                onPressed: () => onUnsave(listing.id),
                icon: const Icon(Icons.bookmark_remove_outlined, size: 18),
                label: const Text('Remove from saved'),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EmptySavedState extends StatelessWidget {
  const _EmptySavedState({required this.onExplorePressed});

  final VoidCallback onExplorePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bookmark_border,
              size: 56,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No saved listings yet',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Browse rooms in Tashkent, open any listing details screen, and tap Save to keep options handy while comparing landlords and student fit.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('empty_saved_explore_button'),
              onPressed: onExplorePressed,
              icon: const Icon(Icons.search),
              label: const Text('Explore listings'),
            ),
          ],
        ),
      ),
    );
  }
}
