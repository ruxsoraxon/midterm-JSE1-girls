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

class LandlordDashboardScreen extends ConsumerWidget {
  const LandlordDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final session = ref.watch(authSessionProvider);

    if (session == null || session.role != UserRole.landlord) {
      return Scaffold(
        appBar: AppBar(title: const Text('Landlord dashboard')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Landlord account required',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign in with a landlord account to manage your rooms and listings.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('dashboard_sign_in_button'),
                  onPressed: () => context.pushNamed('sign-in'),
                  child: const Text('Sign in'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final listingsAsync = ref.watch(myLandlordListingsProvider);
    final savedPhone =
        ref.watch(landlordContactPhoneProvider).asData?.value ?? '';

    void startCreateFlow() {
      ref
          .read(listingDraftProvider.notifier)
          .startNewDraft(contactPhone: savedPhone);
      context.pushNamed('create-listing');
    }

    void startEditFlow(Listing listing) {
      ref
          .read(listingDraftProvider.notifier)
          .loadExistingListing(listing, contactPhone: savedPhone);
      context.pushNamed('create-listing');
    }

    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? null
            : IconButton(
                key: const Key('dashboard_home_button'),
                tooltip: 'Home',
                icon: const Icon(Icons.home_outlined),
                onPressed: () => context.goNamed('welcome'),
              ),
        title: const Text('Landlord dashboard'),
        actions: const [AccountMenuButton()],
      ),
      body: SafeArea(
        child: listingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => ref.invalidate(myLandlordListingsProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (listings) {
            final availableCount = listings
                .where((item) => item.isAvailable)
                .length;
            final unavailableCount = listings
                .where((item) => !item.isAvailable)
                .length;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Signed in as ${session.email}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        key: const Key('dashboard_available_count'),
                        label: 'Available',
                        count: availableCount,
                        icon: Icons.check_circle_outline,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        key: const Key('dashboard_unavailable_count'),
                        label: 'Unavailable',
                        count: unavailableCount,
                        icon: Icons.pause_circle_outline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('dashboard_create_listing_button'),
                  onPressed: startCreateFlow,
                  icon: const Icon(Icons.add_home_outlined),
                  label: const Text('Create new listing'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('dashboard_my_listings_button'),
                  onPressed: () => context.pushNamed('my-listings'),
                  icon: const Icon(Icons.list_alt_outlined),
                  label: Text('My listings (${listings.length})'),
                ),
                const SizedBox(height: 24),
                Text('Your listings', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (listings.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text(
                            'You have not posted any rooms yet. Create your first listing to get started.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: startCreateFlow,
                            icon: const Icon(Icons.add),
                            label: const Text('Post your first room'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...listings
                      .take(3)
                      .map(
                        (listing) => Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            title: Text(listing.title),
                            subtitle: Text(
                              '${listing.district} · ${LandlordListingValidators.formatUzs(listing.monthlyRentUzs)}/mo',
                            ),
                            trailing: Chip(
                              label: Text(
                                listing.isAvailable
                                    ? 'Available'
                                    : 'Unavailable',
                              ),
                            ),
                            onTap: () => startEditFlow(listing),
                          ),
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

class _StatCard extends StatelessWidget {
  const _StatCard({
    super.key,
    required this.label,
    required this.count,
    required this.icon,
  });

  final String label;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text('$count', style: theme.textTheme.headlineMedium),
            Text(label, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
