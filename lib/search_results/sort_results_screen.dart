import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/listing_repository.dart';
import '../data/listing_sort.dart';
import '../data/supabase_listing_repository.dart' show UniversityCampus;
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
    final campuses = ref.watch(loadCampusesProvider);

    void selectCampus(UniversityCampus? value) {
      if (value != null) {
        ref.read(selectedCampusProvider.notifier).select(value);
        return;
      }
      ref.read(selectedCampusProvider.notifier).clear();
      if (ref.read(searchSortProvider) == ListingSort.nearest) {
        ref.read(searchSortProvider.notifier).select(ListingSort.newest);
      }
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
            ...campuses.when(
              data: (items) => [
                _CampusMenu(
                  campuses: items,
                  selected: campus,
                  onSelected: selectCampus,
                ),
              ],
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: CircularProgressIndicator(
                      key: Key('campus_loading'),
                    ),
                  ),
                ),
              ],
              error: (error, stackTrace) => [
                _CampusesError(
                  onRetry: () => ref.invalidate(loadCampusesProvider),
                ),
              ],
            ),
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

/// Value of the "No campus" entry in the campus menu.
const String _noCampusId = '';

/// One dropdown for the campuses, so a long list of universities stays one
/// field. The list scrolls, and typing filters it. The field is empty while no
/// campus is selected, so the student can start typing at once; "No campus" is
/// always offered in the list to clear the choice.
class _CampusMenu extends StatefulWidget {
  const _CampusMenu({
    required this.campuses,
    required this.selected,
    required this.onSelected,
  });

  final List<UniversityCampus> campuses;
  final UniversityCampus? selected;

  /// Called with the chosen campus, or null for "No campus".
  final ValueChanged<UniversityCampus?> onSelected;

  @override
  State<_CampusMenu> createState() => _CampusMenuState();
}

class _CampusMenuState extends State<_CampusMenu> {
  late final TextEditingController _text = TextEditingController(
    text: widget.selected == null ? '' : _label(widget.selected!),
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// The university name, plus the campus name when it adds something.
  static String _label(UniversityCampus campus) =>
      campus.name == campus.universityName
      ? campus.universityName
      : '${campus.universityName} · ${campus.name}';

  @override
  Widget build(BuildContext context) {
    return DropdownMenu<String>(
      key: const Key('campus_menu'),
      controller: _text,
      initialSelection: widget.selected?.id,
      expandedInsets: EdgeInsets.zero,
      menuHeight: 280,
      requestFocusOnTap: true,
      enableFilter: true,
      label: const Text('Campus'),
      hintText: 'No campus',
      filterCallback: (entries, text) {
        final query = text.trim().toLowerCase();
        return [
          for (final entry in entries)
            if (entry.value == _noCampusId ||
                entry.label.toLowerCase().contains(query))
              entry,
        ];
      },
      dropdownMenuEntries: [
        const DropdownMenuEntry<String>(value: _noCampusId, label: 'No campus'),
        for (final campus in widget.campuses)
          DropdownMenuEntry<String>(value: campus.id, label: _label(campus)),
      ],
      onSelected: (id) {
        for (final campus in widget.campuses) {
          if (campus.id == id) {
            widget.onSelected(campus);
            return;
          }
        }
        _text.clear();
        widget.onSelected(null);
      },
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

class _CampusesError extends StatelessWidget {
  const _CampusesError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      key: const Key('campus_error'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: colors.error),
          const SizedBox(height: 8),
          Text(
            'Could not load campuses.',
            style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('campus_retry_button'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
