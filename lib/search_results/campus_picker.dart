import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/listing_repository.dart';
import '../data/supabase_listing_repository.dart' show UniversityCampus;

/// The campus dropdown with its own loading and retryable error states. Shared
/// by the sort screen, the Filters route and the saved-search editor, so every
/// place that picks a campus uses the same catalog and the same behaviour.
class CampusPicker extends ConsumerWidget {
  const CampusPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final UniversityCampus? selected;

  /// Called with the chosen campus, or null for "No campus".
  final ValueChanged<UniversityCampus?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(loadCampusesProvider)
        .when(
          data: (items) => _CampusMenu(
            campuses: items,
            selected: selected,
            onSelected: onSelected,
          ),
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(key: Key('campus_loading')),
            ),
          ),
          error: (error, stackTrace) => _CampusesError(
            onRetry: () => ref.invalidate(loadCampusesProvider),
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
