import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/listing_repository.dart';
import '../data/listing_sort.dart';
import '../explore/explore_providers.dart';
import '../explore/listing_card.dart';
import '../formatters.dart';
import 'search_results_providers.dart';

/// Search results for the current Explore query and filters, with sorting and
/// the distance to the selected campus.
class SearchResultsScreen extends ConsumerWidget {
  const SearchResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(searchResultsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search results'),
        actions: [
          IconButton(
            key: const Key('results_map_button'),
            tooltip: 'Show on map',
            icon: const Icon(Icons.map_outlined),
            onPressed: () => context.pushNamed('map-results'),
          ),
          IconButton(
            key: const Key('results_filters_button'),
            tooltip: 'Filters',
            icon: const Icon(Icons.tune),
            onPressed: () => context.pushNamed('filters'),
          ),
          TextButton.icon(
            key: const Key('results_sort_button'),
            onPressed: () => context.pushNamed('sort-results'),
            icon: const Icon(Icons.sort),
            label: const Text('Sort'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SearchSummary(),
            Expanded(
              child: results.when(
                data: (items) => items.isEmpty
                    ? const _NoResults()
                    : _ResultsList(items: items),
                loading: () => const _LoadingResults(),
                error: (error, stackTrace) => _ResultsError(
                  onRetry: () => ref.invalidate(loadListingsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The active query and filters, and the current sort and campus.
class _SearchSummary extends ConsumerWidget {
  const _SearchSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final query = ref.watch(exploreQueryProvider).trim();
    final maxRent = ref.watch(exploreMaxRentProvider);
    final audience = ref.watch(exploreAudienceProvider);
    final sort = ref.watch(effectiveSearchSortProvider);
    final campus = ref.watch(selectedCampusProvider);
    final hasCriteria = query.isNotEmpty || maxRent != null || audience != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasCriteria)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (query.isNotEmpty)
                  Chip(
                    key: const Key('results_query_chip'),
                    avatar: const Icon(Icons.search, size: 18),
                    label: Text('"$query"'),
                  ),
                if (maxRent != null)
                  Chip(
                    key: const Key('results_rent_chip'),
                    label: Text('Up to ${formatRentUzs(maxRent)}'),
                  ),
                if (audience != null)
                  Chip(
                    key: const Key('results_audience_chip'),
                    label: Text(audience.label),
                  ),
              ],
            )
          else
            Text(
              'Showing all listings',
              key: const Key('results_no_criteria'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 12),
          Text(
            'Sorted by ${sort.label}',
            key: const Key('results_sort_label'),
            style: theme.textTheme.titleSmall,
          ),
          if (campus != null)
            Text.rich(
              TextSpan(
                text: 'Distance from ',
                children: [
                  TextSpan(
                    text: campus.universityName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              key: const Key('results_campus_label'),
              style: theme.textTheme.titleSmall,
            ),
          if (sort == ListingSort.nearest)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Listings without a location appear last.',
                key: const Key('results_unlocated_note'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({required this.items});

  final List<SearchResult> items;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final result = items[index];
        final distance = result.distanceKm;
        return ListingCard(
          listing: result.listing,
          distanceLabel: distance == null ? null : formatDistanceKm(distance),
          onTap: () => context.pushNamed(
            'listing-details',
            pathParameters: {'id': result.listing.id},
          ),
        );
      },
    );
  }
}

class _LoadingResults extends StatelessWidget {
  const _LoadingResults();

  @override
  Widget build(BuildContext context) {
    return const Center(
      key: Key('results_loading'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Loading listings…'),
        ],
      ),
    );
  }
}

/// A failed load. It uses the error colour, an error icon and a Retry button
/// so it can not be mistaken for an empty result.
class _ResultsError extends StatelessWidget {
  const _ResultsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      key: const Key('results_error'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: colors.error),
            const SizedBox(height: 16),
            Text(
              'Could not load listings',
              style: theme.textTheme.titleLarge?.copyWith(color: colors.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Something went wrong. Check your connection and try again.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('results_retry_button'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      key: const Key('results_empty'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 48, color: colors.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              'No listings match your search',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Go back to Explore to change the search or clear the filters.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              key: const Key('results_back_button'),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.goNamed('explore');
                }
              },
              child: const Text('Back to Explore'),
            ),
          ],
        ),
      ),
    );
  }
}
