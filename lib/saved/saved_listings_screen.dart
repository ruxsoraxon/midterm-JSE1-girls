import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../explore/listing_card.dart';
import '../models/listing.dart';
import 'saved_providers.dart';

class SavedListingsScreen extends ConsumerStatefulWidget {
  const SavedListingsScreen({super.key});

  @override
  ConsumerState<SavedListingsScreen> createState() =>
      _SavedListingsScreenState();
}

class _SavedListingsScreenState extends ConsumerState<SavedListingsScreen> {
  final Set<String> _selectedIds = <String>{};

  void _toggleSelection(String listingId) {
    setState(() {
      if (!_selectedIds.add(listingId)) {
        _selectedIds.remove(listingId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final savedListings = ref.watch(savedListingsProvider);
    final validIds = savedListings.map((l) => l.id).toSet();
    _selectedIds.removeWhere((id) => !validIds.contains(id));

    final selectedListings = savedListings
        .where((l) => _selectedIds.contains(l.id))
        .toList(growable: false);
    final canCompare = selectedListings.length >= 2;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved listings')),
      body: SafeArea(
        top: false,
        child: savedListings.isEmpty
            ? _EmptySavedState(
                onExplorePressed: () => context.pushNamed('explore'),
              )
            : Column(
                children: [
                  Expanded(
                    child: _SavedListingsList(
                      listings: savedListings,
                      selectedIds: _selectedIds,
                      onToggleSelect: _toggleSelection,
                      onUnsave: (id) {
                        setState(() => _selectedIds.remove(id));
                        ref.read(savedListingIdsProvider.notifier).unsave(id);
                      },
                      onOpenDetails: (id) => context.pushNamed(
                        'listing-details',
                        pathParameters: {'id': id},
                      ),
                    ),
                  ),
                  _CompareBottomBar(
                    selectedCount: selectedListings.length,
                    canCompare: canCompare,
                    onComparePressed: canCompare
                        ? () => context.pushNamed(
                            'compare-listings',
                            extra: selectedListings,
                          )
                        : null,
                  ),
                ],
              ),
      ),
    );
  }
}

class _CompareBottomBar extends StatelessWidget {
  const _CompareBottomBar({
    required this.selectedCount,
    required this.canCompare,
    required this.onComparePressed,
  });

  final int selectedCount;
  final bool canCompare;
  final VoidCallback? onComparePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              canCompare
                  ? '$selectedCount listings selected'
                  : 'Select at least 2 saved listings to compare',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            key: const Key('compare_selected_button'),
            onPressed: onComparePressed,
            icon: const Icon(Icons.compare_arrows_outlined),
            label: Text('Compare ($selectedCount)'),
          ),
        ],
      ),
    );
  }
}

class _SavedListingsList extends StatelessWidget {
  const _SavedListingsList({
    required this.listings,
    required this.selectedIds,
    required this.onToggleSelect,
    required this.onUnsave,
    required this.onOpenDetails,
  });

  final List<Listing> listings;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggleSelect;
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
        final isSelected = selectedIds.contains(listing.id);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListingCard(
              listing: listing,
              onTap: () => onOpenDetails(listing.id),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Checkbox(
                  key: Key('select_compare_${listing.id}'),
                  value: isSelected,
                  onChanged: (_) => onToggleSelect(listing.id),
                ),
                GestureDetector(
                  onTap: () => onToggleSelect(listing.id),
                  child: const Text('Select to compare'),
                ),
                const Spacer(),
                TextButton.icon(
                  key: Key('unsave_listing_${listing.id}'),
                  onPressed: () => onUnsave(listing.id),
                  icon: const Icon(Icons.bookmark_remove_outlined, size: 18),
                  label: const Text('Remove from saved'),
                ),
              ],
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
