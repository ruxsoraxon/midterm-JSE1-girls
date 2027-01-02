import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/listing_repository.dart';
import '../formatters.dart';
import '../listing_form/rent_parser.dart';
import '../models/listing.dart';
import '../saved/saved_providers.dart';
import 'explore_providers.dart';
import 'listing_card.dart';
import '../auth/account_menu_button.dart';

/// How the student types the maximum rent: full UZS or millions of UZS.
enum _RentUnit { uzs, millions }

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late final TextEditingController _controller;
  late final TextEditingController _rentController;
  _RentUnit _rentUnit = _RentUnit.uzs;
  bool _rentInvalid = false;

  /// The limit the rent field currently stands for.
  int? _fieldRent;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(exploreQueryProvider));
    final maxRent = ref.read(exploreMaxRentProvider);
    _fieldRent = maxRent;
    _rentController = TextEditingController(
      text: maxRent == null ? '' : _rentText(maxRent, _RentUnit.uzs),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _rentController.dispose();
    super.dispose();
  }

  /// The rent in UZS for the text in the field, or null if it is empty or not
  /// a valid amount above 0.
  int? _parseRent(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;
    final parsed = parseRentUzs(
      _rentUnit == _RentUnit.millions ? '${text}m' : text,
    );
    return parsed != null && parsed > 0 ? parsed : null;
  }

  /// Writes [rent] (in UZS) the way the field shows it for [unit].
  String _rentText(int rent, _RentUnit unit) {
    if (unit == _RentUnit.uzs) return rent.toString();
    final whole = rent ~/ 1000000;
    final fraction = (rent % 1000000)
        .toString()
        .padLeft(6, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return fraction.isEmpty ? '$whole' : '$whole.$fraction';
  }

  void _onRentChanged(String value) {
    final rent = _parseRent(value);
    final invalid = value.trim().isNotEmpty && rent == null;
    setState(() => _rentInvalid = invalid);
    // Only an empty field means "no limit". A typing mistake keeps the last
    // valid limit, so it never shows rooms above it.
    if (invalid) return;
    _fieldRent = rent;
    ref.read(exploreMaxRentProvider.notifier).setMaxRent(rent);
  }

  /// The error under the rent field. It names the limit that is still applied,
  /// because the field no longer shows it.
  String _rentError(int? appliedRent) {
    final hint = _rentUnit == _RentUnit.millions
        ? 'Enter millions above 0, for example 3.5.'
        : 'Enter an amount above 0, for example 3500000.';
    return appliedRent == null
        ? hint
        : '$hint Still showing up to ${formatRentUzs(appliedRent)}.';
  }

  /// Opens the results, unless the rent has to be corrected first.
  void _seeResults() {
    if (_rentInvalid) return;
    context.pushNamed('search-results');
  }

  /// Switches the unit and rewrites the field so the filter does not change. An
  /// invalid input is replaced by the limit that is still applied.
  void _changeRentUnit(_RentUnit unit) {
    if (unit == _rentUnit) return;
    final rent = ref.read(exploreMaxRentProvider);
    setState(() {
      _rentUnit = unit;
      _rentInvalid = false;
      _rentController.text = rent == null ? '' : _rentText(rent, unit);
    });
  }

  /// Resets the rent and audience filters. The text search is left as it is.
  void _clearFilters() {
    _rentController.clear();
    _fieldRent = null;
    setState(() => _rentInvalid = false);
    ref.read(exploreMaxRentProvider.notifier).clear();
    ref.read(exploreAudienceProvider.notifier).clear();
  }

  void _clearSearch() {
    _controller.clear();
    ref.read(exploreQueryProvider.notifier).clear();
  }

  bool get _fieldsMatchSearch =>
      _controller.text == ref.read(exploreQueryProvider) &&
      _fieldRent == ref.read(exploreMaxRentProvider);

  /// The Filters route and saved searches change the same search. This writes
  /// those changes into the text fields, so they never show an old value.
  void _syncFields() {
    if (!mounted || _fieldsMatchSearch) return;
    final query = ref.read(exploreQueryProvider);
    final rent = ref.read(exploreMaxRentProvider);
    if (_controller.text != query) _controller.text = query;
    if (_fieldRent != rent) {
      setState(() {
        _fieldRent = rent;
        _rentInvalid = false;
        _rentController.text = rent == null ? '' : _rentText(rent, _rentUnit);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = ref.watch(exploreQueryProvider);
    final listings = ref.watch(exploreListingsProvider);
    final maxRent = ref.watch(exploreMaxRentProvider);
    final audience = ref.watch(exploreAudienceProvider);
    final hasFilters = ref.watch(exploreHasFiltersProvider);
    final inMillions = _rentUnit == _RentUnit.millions;
    final savedCount = ref.watch(savedListingIdsProvider).length;
    if (!_fieldsMatchSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncFields());
    }

    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? null
            : IconButton(
                key: const Key('explore_home_button'),
                tooltip: 'Home',
                icon: const Icon(Icons.home_outlined),
                onPressed: () => context.goNamed('welcome'),
              ),
        title: const Text('Explore rooms'),
        actions: [
          TextButton.icon(
            key: const Key('explore_saved_button'),
            onPressed: () => context.pushNamed('saved'),
            icon: const Icon(Icons.bookmark_border),
            label: Text(savedCount > 0 ? 'Saved ($savedCount)' : 'Saved'),
          ),
          const AccountMenuButton(),
        ],
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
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
                      onChanged: (value) => ref
                          .read(exploreQueryProvider.notifier)
                          .setQuery(value),
                      onSubmitted: (_) => _seeResults(),
                    ),
                  ),
                  // Filter section: label, the one "Clear filters" action,
                  // then the rent and audience controls.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: SizedBox(
                      height: 40,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Filters',
                              style: theme.textTheme.labelLarge,
                            ),
                          ),
                          if (hasFilters || _rentInvalid)
                            TextButton(
                              key: const Key('explore_clear_filters_button'),
                              onPressed: _clearFilters,
                              child: const Text('Clear filters'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: TextField(
                      key: const Key('explore_max_rent_field'),
                      controller: _rentController,
                      keyboardType: inMillions
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : TextInputType.number,
                      inputFormatters: [
                        inMillions
                            ? FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.,]'),
                              )
                            : FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'Maximum monthly rent',
                        hintText: inMillions ? '3.5' : '3500000',
                        suffixIcon: _RentUnitMenu(
                          unit: _rentUnit,
                          onSelected: _changeRentUnit,
                        ),
                        helperText: maxRent != null
                            ? 'Up to ${formatRentUzs(maxRent)}'
                            : inMillions
                            ? 'Amount in millions of UZS'
                            : 'Amount in UZS',
                        helperMaxLines: 2,
                        errorText: _rentInvalid ? _rentError(maxRent) : null,
                        errorMaxLines: 3,
                      ),
                      onChanged: _onRentChanged,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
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
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('explore_see_results_button'),
                        onPressed: _rentInvalid ? null : _seeResults,
                        icon: const Icon(Icons.manage_search),
                        label: const Text('See results'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ...listings.when(
              data: (items) => items.isEmpty
                  ? [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyState(
                          query: query.trim(),
                          hasFilters: hasFilters,
                          onClearSearch: _clearSearch,
                        ),
                      ),
                    ]
                  : [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        sliver: SliverList.separated(
                          itemCount: items.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final listing = items[index];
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
              error: (error, stackTrace) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Could not load listings.'),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(loadListingsProvider),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              loading: () => [
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small unit picker shown at the end of the rent field: "UZS" or "Millions".
class _RentUnitMenu extends StatelessWidget {
  const _RentUnitMenu({required this.unit, required this.onSelected});

  final _RentUnit unit;
  final ValueChanged<_RentUnit> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopupMenuButton<_RentUnit>(
      key: const Key('explore_rent_unit'),
      tooltip: 'Rent unit',
      initialValue: unit,
      onSelected: onSelected,
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: _RentUnit.uzs,
          child: Text('UZS', key: Key('explore_rent_unit_uzs')),
        ),
        PopupMenuItem(
          value: _RentUnit.millions,
          child: Text('Millions', key: Key('explore_rent_unit_millions')),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.only(left: 8, right: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              unit == _RentUnit.uzs ? 'UZS' : 'Millions',
              key: const Key('explore_rent_unit_label'),
              style: theme.textTheme.labelLarge,
            ),
            const Icon(Icons.arrow_drop_down),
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
  });

  final String query;
  final bool hasFilters;
  final VoidCallback onClearSearch;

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
                  ? 'Try a higher maximum rent or a different audience, '
                        'or clear the filters above.'
                  : hasQuery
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
