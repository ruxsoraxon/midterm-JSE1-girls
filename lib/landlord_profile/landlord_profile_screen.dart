import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/account_menu_button.dart';
import '../auth/auth_providers.dart';
import '../explore/listing_card.dart';
import '../models/landlord.dart';
import 'landlord_profile_providers.dart';

class LandlordProfileScreen extends ConsumerWidget {
  const LandlordProfileScreen({super.key, required this.landlordId});

  final String landlordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(landlordProfileProvider(landlordId));
    final session = ref.watch(authSessionProvider);
    final isOwnAccount = session?.userId == landlordId;

    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? null
            : IconButton(
                key: const Key('landlord_home_button'),
                tooltip: 'Home',
                icon: const Icon(Icons.home_outlined),
                onPressed: () => context.goNamed('welcome'),
              ),
        title: const Text('Landlord profile'),
        actions: const [AccountMenuButton()],
      ),
      body: SafeArea(
        top: false,
        child: profile != null
            ? _ProfileBody(profile: profile)
            : isOwnAccount
            ? const _NewLandlordWelcome()
            : const _NotFound(),
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'This landlord could not be found.',
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _NewLandlordWelcome extends StatelessWidget {
  const _NewLandlordWelcome();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = LandlordTrustBadge.fromPostingCount(0);

    return Center(
      key: const Key('new_landlord_welcome'),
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
            Text('Welcome, landlord', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'You have no listings yet. New landlords start as '
              '"${badge.label}". Post your first room so students can find it.',
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('new_landlord_post_button'),
              onPressed: () => context.pushNamed('create-listing'),
              icon: const Icon(Icons.add_home_outlined),
              label: const Text('Post a room'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.profile});

  final LandlordProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Header(landlord: profile.landlord),
        const SizedBox(height: 16),
        _FeedbackCard(profile: profile),
        const SizedBox(height: 12),
        _TrustCard(profile: profile),
        const SizedBox(height: 20),
        Text('Listings', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (profile.listings.isEmpty)
          Text('No listings yet.', style: theme.textTheme.bodyMedium)
        else
          for (final listing in profile.listings) ...[
            ListingCard(listing: listing),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.landlord});

  final Landlord landlord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final initial = landlord.name.isEmpty ? '?' : landlord.name[0];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: colors.primaryContainer,
          child: Text(
            initial,
            style: theme.textTheme.titleLarge?.copyWith(color: colors.primary),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(landlord.name, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    landlord.isVerified
                        ? Icons.verified_outlined
                        : Icons.info_outline,
                    size: 18,
                    color: landlord.isVerified
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    landlord.isVerified ? 'Verified' : 'Not verified yet',
                    style: theme.textTheme.labelLarge,
                  ),
                ],
              ),
              if (landlord.trustSummary.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  landlord.trustSummary,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.profile});

  final LandlordProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final landlord = profile.landlord;
    final reviews = landlord.reviewCount == 1
        ? '1 student review'
        : '${landlord.reviewCount} student reviews';

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Student feedback', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.star_rounded, color: colors.primary),
                const SizedBox(width: 4),
                Text(
                  landlord.rating.toStringAsFixed(1),
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(width: 8),
                Text(reviews, style: theme.textTheme.bodyMedium),
              ],
            ),
            const SizedBox(height: 16),
            Text('Landlord activity', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Active postings: ${profile.activePostingCount} '
              'of ${profile.listings.length}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Member since ${landlord.joinedAt.year}',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustCard extends StatelessWidget {
  const _TrustCard({required this.profile});

  final LandlordProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final trust = profile.trust;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Trust indicator', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Chip(
              avatar: const Icon(Icons.shield_outlined, size: 18),
              label: Text(trust.badge.label),
            ),
            const SizedBox(height: 12),
            Text(trust.reason, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(
              'Tip: ${trust.advice}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'This indicator is a simple rule based on posting counts. '
              'It is not an AI judgment.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
