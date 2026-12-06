import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../saved/saved_providers.dart';
import 'explore_providers.dart';
import 'listing_card.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(exploreQueryProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _controller.clear();
    ref.read(exploreQueryProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(exploreQueryProvider);
    final listings = ref.watch(exploreListingsProvider);
    final savedCount = ref.watch(savedListingIdsProvider).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore rooms'),
        actions: [
 20-feature-save-and-unsave-listings
          TextButton.icon(
            key: const Key('explore_saved_button'),
            onPressed: () => context.pushNamed('saved'),
            icon: const Icon(Icons.bookmark_border),
            label: Text(savedCount > 0 ? 'Saved ($savedCount)' : 'Saved'),

          IconButton(
            key: const Key('my_requests_button'),
            tooltip: 'My viewing requests',
            icon: const Icon(Icons.event_note_outlined),
            onPressed: () => context.pushNamed('viewing-requests'),
 main
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                key: const Key('explore_search_field'),
                controller: _controller,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search by district, title or amenity',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          key: const Key('explore_clear_button'),
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close),
                          onPressed: _clearSearch,
                        ),
                ),
                onChanged: (value) =>
                    ref.read(exploreQueryProvider.notifier).setQuery(value),
              ),
            ),
            Expanded(
              child: listings.isEmpty
                  ? _EmptyState(query: query.trim(), onClear: _clearSearch)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: listings.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final listing = listings[index];
                        return ListingCard(
                          listing: listing,
                          onTap: () => context.pushNamed(
                            'listing-details',
                            pathParameters: {'id': listing.id},
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.query, required this.onClear});

  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasQuery = query.isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 48, color: colors.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              hasQuery ? 'No listings match "$query"' : 'No listings yet',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              hasQuery
                  ? 'Try a district, a street or an amenity like Wi-Fi.'
                  : 'New rooms will appear here.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (hasQuery) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                key: const Key('explore_empty_clear_button'),
                onPressed: onClear,
                child: const Text('Clear search'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
