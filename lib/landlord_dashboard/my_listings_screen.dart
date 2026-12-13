import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/account_menu_button.dart';
import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../models/listing.dart';
import 'landlord_listing_validators.dart';
import 'landlord_listings_repository.dart';
import 'listing_draft.dart';

class MyListingsScreen extends ConsumerWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final session = ref.watch(authSessionProvider);

    if (session == null || session.role != UserRole.landlord) {
      return Scaffold(
        appBar: AppBar(title: const Text('My listings')),
        body: const Center(
          child: Text('Sign in as a landlord to view your listings.'),
        ),
      );
    }

    final listingsAsync = ref.watch(myLandlordListingsProvider);
    final savedPhone =
        ref.watch(landlordContactPhoneProvider).asData?.value ?? '';

    void startCreate() {
      ref
          .read(listingDraftProvider.notifier)
          .startNewDraft(contactPhone: savedPhone);
      context.pushNamed('create-listing');
    }

    void startEdit(Listing listing) {
      ref
          .read(listingDraftProvider.notifier)
          .loadExistingListing(listing, contactPhone: savedPhone);
      context.pushNamed('create-listing');
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My listings'),
        actions: [
          IconButton(
            key: const Key('my_listings_add_button'),
            tooltip: 'Create listing',
            icon: const Icon(Icons.add),
            onPressed: startCreate,
          ),
          const AccountMenuButton(),
        ],
      ),
      body: SafeArea(
        child: listingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(error.toString(), textAlign: TextAlign.center),
            ),
          ),
          data: (listings) {
            // Defensive ownership filter: only active landlord's listings.
            final owned = listings
                .where((item) => item.landlordId == session.userId)
                .toList(growable: false);

            if (owned.isEmpty) {
              return Center(
                key: const Key('my_listings_empty'),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.home_work_outlined,
                        size: 48,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No listings yet',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Create a listing to publish your room for students.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        key: const Key('my_listings_empty_create_button'),
                        onPressed: startCreate,
                        icon: const Icon(Icons.add_home_outlined),
                        label: const Text('Create listing'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final available = owned
                .where((item) => item.isAvailable)
                .toList(growable: false);
            final unavailable = owned
                .where((item) => !item.isAvailable)
                .toList(growable: false);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _SectionHeader(
                  key: const Key('my_listings_available_header'),
                  title: 'Available (${available.length})',
                ),
                const SizedBox(height: 8),
                if (available.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text('No available listings right now.'),
                  )
                else
                  ...available.map(
                    (listing) => _OwnedListingCard(
                      listing: listing,
                      onEdit: () => startEdit(listing),
                    ),
                  ),
                const SizedBox(height: 16),
                _SectionHeader(
                  key: const Key('my_listings_unavailable_header'),
                  title: 'Unavailable (${unavailable.length})',
                ),
                const SizedBox(height: 8),
                if (unavailable.isEmpty)
                  const Text('No unavailable listings.')
                else
                  ...unavailable.map(
                    (listing) => _OwnedListingCard(
                      listing: listing,
                      onEdit: () => startEdit(listing),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium);
  }
}

class _OwnedListingCard extends StatelessWidget {
  const _OwnedListingCard({required this.listing, required this.onEdit});

  final Listing listing;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusLabel = listing.isAvailable ? 'Available' : 'Unavailable';

    return Card(
      key: Key('owned_listing_${listing.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    listing.title,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: listing.isAvailable
                        ? colors.primaryContainer
                        : colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: listing.isAvailable
                          ? colors.onPrimaryContainer
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${listing.district}${listing.address.isNotEmpty ? ' · ${listing.address}' : ''}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${LandlordListingValidators.formatUzs(listing.monthlyRentUzs)} / month',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                OutlinedButton.icon(
                  key: Key('edit_listing_${listing.id}'),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
