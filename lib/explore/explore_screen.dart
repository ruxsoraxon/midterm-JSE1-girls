import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../formatters.dart';
import '../listing_form/rent_parser.dart';
import '../models/listing.dart';
import 'explore_providers.dart';
import 'listing_card.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late final TextEditingController _controller;
  late final TextEditingController _rentController;
  bool _rentInvalid = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(exploreQueryProvider));
    final maxRent = ref.read(exploreMaxRentProvider);
    _rentController = TextEditingController(
      text: maxRent == null ? '' : maxRent.toString(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _rentController.dispose();
    super.dispose();
  }

  void _setMaxRent(String value) {
    final parsed = parseRentUzs(value);
    final valid = parsed != null && parsed > 0;
    setState(() => _rentInvalid = value.trim().isNotEmpty && !valid);
    ref.read(exploreMaxRentProvider.notifier).setMaxRent(valid ? parsed : null);
  }

  /// Resets the rent and audience filters. The text search is left as it is.
  void _clearFilters() {
    _rentController.clear();
    setState(() => _rentInvalid = false);
    ref.read(exploreMaxRentProvider.notifier).clear();
    ref.read(exploreAudienceProvider.notifier).clear();
  }

  void _clearSearch() {
    _controller.clear();
    ref.read(exploreQueryProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(exploreQueryProvider);
    final listings = ref.watch(exploreListingsProvider);
    final maxRent = ref.watch(exploreMaxRentProvider);
    final audience = ref.watch(exploreAudienceProvider);
    final hasFilters = ref.watch(exploreHasFiltersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore rooms'),
        actions: [
          IconButton(
            key: const Key('my_requests_button'),
            tooltip: 'My viewing requests',
            icon: const Icon(Icons.event_note_outlined),
            onPressed: () => context.pushNamed('viewing-requests'),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                key: const Key('explore_max_rent_field'),
                controller: _rentController,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  labelText: 'Maximum monthly rent (UZS)',
                  hintText: '3500000 or 3.5M',
                  helperText: maxRent == null
                      ? 'Amount in UZS'
                      : 'Up to ${formatRentUzs(maxRent)}',
                  errorText: _rentInvalid
                      ? 'Enter digits (3500000) or millions (3.5M).'
                      : null,
                ),
                onChanged: _setMaxRent,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final option in ListingAudience.values)
                          ChoiceChip(
                            key: Key('explore_audience_${option.name}'),
                            label: Text(option.label),
                            selected: audience == option,
                            onSelected: (selected) => ref
                                .read(exploreAudienceProvider.notifier)
                                .select(selected ? option : null),
                          ),
                      ],
                    ),
                  ),
                  if (hasFilters)
                    TextButton(
                      key: const Key('explore_clear_filters_button'),
                      onPressed: _clearFilters,
                      child: const Text('Clear filters'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: listings.isEmpty
                  ? _EmptyState(
                      query: query.trim(),
                      hasFilters: hasFilters,
                      onClearSearch: _clearSearch,
                      onClearFilters: _clearFilters,
                    )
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
  const _EmptyState({
    required this.query,
    required this.hasFilters,
    required this.onClearSearch,
    required this.onClearFilters,
  });

  final String query;
  final bool hasFilters;
  final VoidCallback onClearSearch;
  final VoidCallback onClearFilters;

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
              hasFilters
                  ? (hasQuery
                        ? 'No listings match "$query" with these filters'
                        : 'No listings match your filters')
                  : (hasQuery
                        ? 'No listings match "$query"'
                        : 'No listings yet'),
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters
                  ? 'Try a higher maximum rent or a different audience.'
                  : hasQuery
                  ? 'Try a district, a street or an amenity like Wi-Fi.'
                  : 'New rooms will appear here.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (hasFilters) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                key: const Key('explore_empty_clear_filters_button'),
                onPressed: onClearFilters,
                child: const Text('Clear filters'),
              ),
            ],
            if (hasQuery) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                key: const Key('explore_empty_clear_button'),
                onPressed: onClearSearch,
                child: const Text('Clear search'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
