import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../data/listing_repository.dart';
import '../data/supabase_listing_repository.dart' show UniversityCampus;
import '../explore/explore_providers.dart';
import '../formatters.dart';
import '../search_results/search_results_providers.dart';
import 'saved_search.dart';
import 'saved_search_editor.dart';
import 'saved_search_providers.dart';
import 'saved_search_repository.dart';

/// The Search preferences route: the list of saved searches and the place to
/// create, edit, reopen and remove them. The editor is a sheet on this route,
/// so there is no separate saved-search route.
class SearchPreferencesScreen extends ConsumerWidget {
  const SearchPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Search preferences')),
      body: SafeArea(
        top: false,
        child: switch (session) {
          null => const _Message(
            key: Key('search_prefs_signed_out'),
            icon: Icons.lock_outline,
            title: 'Sign in to save searches',
            body:
                'Saved searches keep your filters and campus, and come back '
                'when you sign in again.',
            action: _SignInButton(),
          ),
          AuthSession(roleSelected: false) => const _Message(
            key: Key('search_prefs_role_needed'),
            icon: Icons.person_outline,
            title: 'Choose your role first',
            body: 'Saved searches are for student accounts.',
            action: _ChooseRoleButton(),
          ),
          AuthSession(role: UserRole.landlord) => const _Message(
            key: Key('search_prefs_students_only'),
            icon: Icons.person_outline,
            title: 'Saved searches are for students',
            body: 'Sign in with a student account to save searches.',
          ),
          _ => const _SavedSearchList(),
        },
      ),
    );
  }
}

class _SignInButton extends StatelessWidget {
  const _SignInButton();

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const Key('search_prefs_sign_in_button'),
      onPressed: () => context.pushNamed('sign-in'),
      child: const Text('Sign in'),
    );
  }
}

class _ChooseRoleButton extends StatelessWidget {
  const _ChooseRoleButton();

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const Key('search_prefs_choose_role_button'),
      onPressed: () => context.pushNamed('role-selection'),
      child: const Text('Choose role'),
    );
  }
}

class _SavedSearchList extends ConsumerWidget {
  const _SavedSearchList();

  void _showError(BuildContext context, SavedSearchException error) =>
      _showMessage(context, error.message);

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// A new saved search starts from what the student is searching for now.
  SavedSearchInput _currentSearch(WidgetRef ref) => SavedSearchInput(
    name: 'My search',
    query: ref.read(exploreQueryProvider).trim(),
    maxMonthlyRentUzs: ref.read(exploreMaxRentProvider),
    audience: ref.read(exploreAudienceProvider),
    campusId: ref.read(selectedCampusProvider)?.id,
  );

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final input = await showSavedSearchEditor(
      context,
      title: 'New saved search',
      initial: _currentSearch(ref),
    );
    if (input == null || !context.mounted) return;
    try {
      await ref.read(savedSearchesProvider.notifier).add(input);
    } on SavedSearchException catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    SavedSearch search,
  ) async {
    final input = await showSavedSearchEditor(
      context,
      title: 'Edit saved search',
      initial: search,
    );
    if (input == null || !context.mounted) return;
    try {
      await ref.read(savedSearchesProvider.notifier).edit(search.id, input);
    } on SavedSearchException catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    SavedSearch search,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this search?'),
        content: Text('"${search.name}" will be deleted.'),
        actions: [
          TextButton(
            key: const Key('search_remove_cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('search_remove_confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(savedSearchesProvider.notifier).remove(search.id);
    } on SavedSearchException catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  /// Puts the saved search back into the shared search state and opens the
  /// results. The campus is looked up in the current catalog; if it is gone
  /// the search still opens, without a campus. If the catalog can not be
  /// loaded, a message says why there are no distances.
  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    SavedSearch search,
  ) async {
    UniversityCampus? campus;
    final campusId = search.campusId;
    if (campusId != null) {
      try {
        final campuses = await ref.read(loadCampusesProvider.future);
        for (final candidate in campuses) {
          if (candidate.id == campusId) campus = candidate;
        }
      } on Object {
        if (!context.mounted) return;
        _showMessage(
          context,
          'Could not load campuses, so this search opened without its campus.',
        );
      }
    }
    if (!context.mounted) return;
    ref.read(exploreQueryProvider.notifier).setQuery(search.query);
    ref
        .read(exploreMaxRentProvider.notifier)
        .setMaxRent(search.maxMonthlyRentUzs);
    ref.read(exploreAudienceProvider.notifier).select(search.audience);
    if (campus == null) {
      ref.read(selectedCampusProvider.notifier).clear();
    } else {
      ref.read(selectedCampusProvider.notifier).select(campus);
    }
    ref.read(savedSearchOpensProvider.notifier).record();
    context.pushNamed('search-results');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searches = ref.watch(savedSearchesProvider);
    final campuses = ref.watch(loadCampusesProvider);

    return searches.when(
      loading: () => const Center(
        child: CircularProgressIndicator(key: Key('search_prefs_loading')),
      ),
      error: (error, stackTrace) => _Message(
        key: const Key('search_prefs_error'),
        icon: Icons.error_outline,
        title: 'Could not load saved searches',
        body: error is SavedSearchException
            ? error.message
            : 'Something went wrong. Please try again.',
        isError: true,
        action: FilledButton.icon(
          key: const Key('search_prefs_retry_button'),
          onPressed: () => ref.invalidate(savedSearchesProvider),
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ),
      data: (items) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          FilledButton.icon(
            key: const Key('search_prefs_new_button'),
            onPressed: () => _create(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('New saved search'),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const _Message(
              key: Key('search_prefs_empty'),
              icon: Icons.bookmarks_outlined,
              title: 'No saved searches yet',
              body:
                  'Save a search to come back to its filters and campus '
                  'later.',
            )
          else
            for (final search in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SavedSearchCard(
                  search: search,
                  campuses: campuses.value,
                  onOpen: () => _open(context, ref, search),
                  onEdit: () => _edit(context, ref, search),
                  onRemove: () => _remove(context, ref, search),
                ),
              ),
        ],
      ),
    );
  }
}

class _SavedSearchCard extends StatelessWidget {
  const _SavedSearchCard({
    required this.search,
    required this.campuses,
    required this.onOpen,
    required this.onEdit,
    required this.onRemove,
  });

  final SavedSearch search;

  /// The campus catalog, or null while it has not loaded.
  final List<UniversityCampus>? campuses;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  String? _campusLabel() {
    final id = search.campusId;
    if (id == null) return null;
    if (campuses == null) return 'Campus';
    for (final campus in campuses!) {
      if (campus.id == id) return 'Near ${campus.universityName}';
    }
    return 'Campus no longer available';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parts = [
      if (search.query.isNotEmpty) '"${search.query}"',
      if (search.maxMonthlyRentUzs != null)
        'Up to ${formatRentUzs(search.maxMonthlyRentUzs!)}',
      if (search.audience != null) search.audience!.label,
      ?_campusLabel(),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              search.name,
              key: Key('search_name_${search.id}'),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              parts.isEmpty ? 'All listings' : parts.join(' · '),
              key: Key('search_summary_${search.id}'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  key: Key('search_open_${search.id}'),
                  onPressed: onOpen,
                  child: const Text('Open'),
                ),
                TextButton(
                  key: Key('search_edit_${search.id}'),
                  onPressed: onEdit,
                  child: const Text('Edit'),
                ),
                TextButton(
                  key: Key('search_remove_${search.id}'),
                  onPressed: onRemove,
                  child: const Text('Remove'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final bool isError;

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
              icon,
              size: 48,
              color: isError ? colors.error : colors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                color: isError ? colors.error : null,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
