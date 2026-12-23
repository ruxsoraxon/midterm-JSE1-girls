import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/listing_sort.dart';
import '../data/supabase_listing_repository.dart' show UniversityCampus;
import 'campus_picker.dart';
import 'search_results_providers.dart';

/// Focused screen for choosing how results are sorted and which campus the
/// distances are measured from. Choices apply at once and are kept when the
/// student goes back to the results.
class SortResultsScreen extends ConsumerWidget {
  const SortResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sort = ref.watch(effectiveSearchSortProvider);
    final campus = ref.watch(selectedCampusProvider);

    void selectCampus(UniversityCampus? value) {
      if (value != null) {
        ref.read(selectedCampusProvider.notifier).select(value);
        return;
      }
      ref.read(selectedCampusProvider.notifier).clear();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Sort results')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            Text('Sort by', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            for (final option in ListingSort.values)
              _OptionTile(
                key: Key('sort_option_${option.name}'),
                title: option.label,
                subtitle: option == ListingSort.nearest && campus == null
                    ? 'Choose a campus below to use this'
                    : null,
                selected: sort == option,
                enabled: option != ListingSort.nearest || campus != null,
                onTap: () =>
                    ref.read(searchSortProvider.notifier).select(option),
              ),
            const SizedBox(height: 16),
            Text('Distance from campus', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Approximate straight-line distance, not walking or driving '
              'time.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            CampusPicker(selected: campus, onSelected: selectCampus),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('sort_done_button'),
              onPressed: () => context.pop(),
              child: const Text('Show results'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      selected: selected,
      enabled: enabled,
      onTap: onTap,
    );
  }
}
