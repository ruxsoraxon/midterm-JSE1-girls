import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/listing_repository.dart';
import '../formatters.dart';
import '../listing_form/listing_photo_image.dart';
import '../models/listing.dart';
import '../saved/saved_providers.dart';

class ListingDetailsScreen extends ConsumerWidget {
  const ListingDetailsScreen({super.key, required this.listingId});

  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingState = ref.watch(loadListingByIdProvider(listingId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Room details'),
        actions: [
          if (listingState case AsyncData(value: final listing?))
            IconButton(
              key: const Key('details_save_action'),
              tooltip: ref.watch(isListingSavedProvider(listing.id))
                  ? 'Unsave listing'
                  : 'Save listing',
              icon: Icon(
                ref.watch(isListingSavedProvider(listing.id))
                    ? Icons.bookmark
                    : Icons.bookmark_border,
              ),
              onPressed: () =>
                  ref.read(savedListingIdsProvider.notifier).toggle(listing.id),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: listingState.when(
          data: (listing) => listing == null
              ? const _ListingNotFound()
              : _ListingDetails(
                  listing: listing,
                  isSaved: ref.watch(isListingSavedProvider(listing.id)),
                  onToggleSaved: () => ref
                      .read(savedListingIdsProvider.notifier)
                      .toggle(listing.id),
                ),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load this listing.'),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(loadListingByIdProvider(listingId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}

class _ListingNotFound extends StatelessWidget {
  const _ListingNotFound();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'This listing could not be found.',
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _ListingDetails extends StatelessWidget {
  const _ListingDetails({
    required this.listing,
    required this.isSaved,
    required this.onToggleSaved,
  });

  final Listing listing;
  final bool isSaved;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _ListingImage(
          photoUrls: listing.photoUrls,
          onTap: () => context.pushNamed(
            'listing-gallery',
            pathParameters: {'id': listing.id},
          ),
        ),
        const SizedBox(height: 20),
        Text(listing.title, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          '${listing.district} · ${listing.propertyType}',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          formatRentUzs(listing.monthlyRentUzs),
          style: theme.textTheme.titleLarge?.copyWith(color: colors.primary),
        ),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          key: const Key('details_save_button'),
          onPressed: onToggleSaved,
          icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
          label: Text(isSaved ? 'Saved' : 'Save listing'),
        ),
        const SizedBox(height: 20),
        _DetailRow(label: 'Address', value: listing.address),
        _DetailRow(label: 'Who it is for', value: listing.forWhom.label),
        _DetailRow(
          label: 'Availability',
          value: listing.isAvailable ? 'Available' : 'Not available',
        ),
        const SizedBox(height: 16),
        Text('About this room', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(listing.description, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('contact_landlord_button'),
          onPressed: () => context.pushNamed(
            'contact-landlord',
            pathParameters: {'id': listing.id},
          ),
          icon: const Icon(Icons.phone_outlined),
          label: const Text('Contact landlord'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('request_viewing_button'),
          onPressed: () => context.pushNamed(
            'contact-landlord',
            pathParameters: {'id': listing.id},
          ),
          icon: const Icon(Icons.event_available_outlined),
          label: const Text('Request a viewing'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.pushNamed(
            'landlord-profile',
            pathParameters: {'id': listing.landlordId},
          ),
          icon: const Icon(Icons.person_outline),
          label: const Text('View landlord profile'),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          const SizedBox(height: 2),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class _ListingImage extends StatelessWidget {
  const _ListingImage({required this.photoUrls, required this.onTap});

  final List<String> photoUrls;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.primaryContainer,
      child: Icon(Icons.home_work_outlined, color: colors.primary, size: 48),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('listing_details_gallery_trigger'),
          onTap: onTap,
          child: SizedBox(
            height: 220,
            child: Stack(
              fit: StackFit.expand,
              children: [
                photoUrls.isEmpty
                    ? placeholder
                    : ListingPhotoImage(photoUrl: photoUrls.first),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: FilledButton.tonalIcon(
                    key: const Key('view_gallery_button'),
                    onPressed: onTap,
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(
                      photoUrls.isEmpty
                          ? 'View gallery'
                          : 'View gallery (${photoUrls.length})',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
