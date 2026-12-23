import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/listing_repository.dart';
import '../data/supabase_listing_repository.dart' show UniversityCampus;
import '../models/listing.dart';
import '../search_filters/audience_chips.dart';
import '../search_filters/rent_limit_field.dart';
import '../search_results/campus_picker.dart';
import 'saved_search.dart';

/// Opens the editor in a bottom sheet on the Search preferences route (it is
/// not a route of its own). Returns the edited fields, or null if cancelled.
Future<SavedSearchInput?> showSavedSearchEditor(
  BuildContext context, {
  required String title,
  required SavedSearchInput initial,
}) {
  return showModalBottomSheet<SavedSearchInput>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _SavedSearchEditor(title: title, initial: initial),
  );
}

class _SavedSearchEditor extends ConsumerStatefulWidget {
  const _SavedSearchEditor({required this.title, required this.initial});

  final String title;
  final SavedSearchInput initial;

  @override
  ConsumerState<_SavedSearchEditor> createState() => _SavedSearchEditorState();
}

class _SavedSearchEditorState extends ConsumerState<_SavedSearchEditor> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initial.name,
  );
  late final TextEditingController _query = TextEditingController(
    text: widget.initial.query,
  );
  late int? _maxRent = widget.initial.maxMonthlyRentUzs;
  late ListingAudience? _audience = widget.initial.audience;
  late String? _campusId = widget.initial.campusId;
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    _query.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Give this search a name.');
      return;
    }
    Navigator.of(context).pop(
      SavedSearchInput(
        name: name,
        query: _query.text.trim(),
        maxMonthlyRentUzs: _maxRent,
        audience: _audience,
        campusId: _campusId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final campuses = ref.watch(loadCampusesProvider).value;
    UniversityCampus? selectedCampus;
    for (final campus in campuses ?? const <UniversityCampus>[]) {
      if (campus.id == _campusId) selectedCampus = campus;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        children: [
          Text(widget.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            key: const Key('saved_search_name_field'),
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: 'Name',
              errorText: _nameError,
            ),
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('saved_search_query_field'),
            controller: _query,
            decoration: const InputDecoration(
              labelText: 'Search text',
              hintText: 'District, title or amenity',
            ),
          ),
          const SizedBox(height: 16),
          RentLimitField(
            value: _maxRent,
            onChanged: (value) => setState(() => _maxRent = value),
          ),
          const SizedBox(height: 16),
          AudienceChips(
            keyPrefix: 'saved_search_audience',
            selected: _audience,
            onChanged: (value) => setState(() => _audience = value),
          ),
          const SizedBox(height: 16),
          CampusPicker(
            selected: selectedCampus,
            onSelected: (campus) => setState(() => _campusId = campus?.id),
          ),
          if (_campusId != null &&
              campuses != null &&
              selectedCampus == null) ...[
            const SizedBox(height: 8),
            Text(
              'The saved campus is no longer available. Pick another or '
              'choose No campus.',
              key: const Key('saved_search_campus_missing'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('saved_search_cancel_button'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const Key('saved_search_save_button'),
                  onPressed: _save,
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
