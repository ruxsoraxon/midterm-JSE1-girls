import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/supabase_listing_repository.dart' show UniversityCampus;
import '../explore/explore_providers.dart';
import '../models/listing.dart';
import '../search_results/campus_picker.dart';
import '../search_results/search_results_providers.dart';
import 'audience_chips.dart';
import 'rent_limit_field.dart';

/// The Filters route. It edits the same state as Explore and the results
/// screen (text query, maximum rent, audience and campus) and does not keep a
/// filter model of its own: Apply writes the draft to those providers and goes
/// back to the results.
class FiltersScreen extends ConsumerStatefulWidget {
  const FiltersScreen({super.key});

  @override
  ConsumerState<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends ConsumerState<FiltersScreen> {
  late final TextEditingController _query = TextEditingController(
    text: ref.read(exploreQueryProvider),
  );
  late int? _maxRent = ref.read(exploreMaxRentProvider);
  late ListingAudience? _audience = ref.read(exploreAudienceProvider);
  late UniversityCampus? _campus = ref.read(selectedCampusProvider);

  /// Changes when the draft is reloaded, so the campus field starts again.
  int _draftVersion = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Writes the draft to the shared state and returns to the results.
  /// [clearFilters] drops the rent and audience filters first. The text search
  /// and the campus are kept, as "Clear filters" does on Explore.
  void _apply({bool clearFilters = false}) {
    ref.read(exploreQueryProvider.notifier).setQuery(_query.text);
    ref
        .read(exploreMaxRentProvider.notifier)
        .setMaxRent(clearFilters ? null : _maxRent);
    ref
        .read(exploreAudienceProvider.notifier)
        .select(clearFilters ? null : _audience);
    final campus = _campus;
    if (campus == null) {
      ref.read(selectedCampusProvider.notifier).clear();
    } else {
      ref.read(selectedCampusProvider.notifier).select(campus);
    }
    if (context.canPop()) {
      context.pop();
    } else {
      // Opened directly by its URL, so there is nothing to go back to.
      context.goNamed('search-results');
    }
  }

  (String, int?, ListingAudience?, String?) _sharedSearch() => (
    ref.read(exploreQueryProvider),
    ref.read(exploreMaxRentProvider),
    ref.read(exploreAudienceProvider),
    ref.read(selectedCampusProvider)?.id,
  );

  /// Opens the saved searches. Opening one changes the shared search, so the
  /// draft is reloaded on return: Apply would otherwise put the old search
  /// back. If nothing changed, the draft is kept.
  Future<void> _openSavedSearches() async {
    final before = _sharedSearch();
    await context.pushNamed('search-preferences');
    if (!mounted || _sharedSearch() == before) return;
    setState(() {
      _query.text = ref.read(exploreQueryProvider);
      _maxRent = ref.read(exploreMaxRentProvider);
      _audience = ref.read(exploreAudienceProvider);
      _campus = ref.read(selectedCampusProvider);
      _draftVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasFilters = _maxRent != null || _audience != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Filters'),
        actions: [
          TextButton.icon(
            key: const Key('filters_saved_searches_button'),
            onPressed: _openSavedSearches,
            icon: const Icon(Icons.bookmarks_outlined),
            label: const Text('Saved searches'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            Text('Search', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              key: const Key('filters_query_field'),
              controller: _query,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'Search by district, title or amenity',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 40,
              child: Row(
                children: [
                  Expanded(
                    child: Text('Filters', style: theme.textTheme.titleMedium),
                  ),
                  if (hasFilters)
                    TextButton(
                      key: const Key('filters_clear_button'),
                      onPressed: () => _apply(clearFilters: true),
                      child: const Text('Clear filters'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            RentLimitField(
              value: _maxRent,
              onChanged: (value) => setState(() => _maxRent = value),
            ),
            const SizedBox(height: 16),
            AudienceChips(
              keyPrefix: 'filters_audience',
              selected: _audience,
              onChanged: (value) => setState(() => _audience = value),
            ),
            const SizedBox(height: 24),
            Text('Distance from campus', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Shows the approximate straight-line distance to each listing.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            CampusPicker(
              key: ValueKey(_draftVersion),
              selected: _campus,
              onSelected: (campus) => setState(() => _campus = campus),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('filters_apply_button'),
              onPressed: _apply,
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }
}
