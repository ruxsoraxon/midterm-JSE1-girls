# `lib/search_preferences/`

Saved searches, at the Search preferences route (`/search-preferences`).

## Responsibility
The one route that lists saved searches and edits them. The editor is a sheet on
this route, so there is no separate saved-search route. A signed-in student can
create, edit, reopen and remove saved searches, each with its text, rent,
audience and campus.

## Files
- `saved_search.dart`: `SavedSearchInput` and `SavedSearch`. The campus is kept
  by ID.
- `saved_search_repository.dart`: the repository interface and its two
  implementations. Sample mode uses `LocalSavedSearchRepository` (one list per
  account in `shared_preferences`). Supabase mode uses
  `SupabaseSavedSearchRepository` (the `saved_searches` table with row-level
  security, using the signed-in account's access token; it makes its own small
  requests and does not change the shared Supabase client).
- `saved_search_providers.dart`: the store and repository providers and
  `savedSearchesProvider`, which rebuilds when the account changes.
  `savedSearchOpensProvider` counts opened searches, so the Filters route knows
  when to drop its draft.
- `saved_search_editor.dart`: the editor sheet.
- `search_preferences_screen.dart`: `SearchPreferencesScreen`.

## Main flow
1. Signed-out visitors are asked to sign in, accounts without a role are asked
   to choose one, and landlord accounts are told this is for students.
2. "New saved search" opens the editor filled with the current search. The
   X in the name field clears the suggested name.
3. "Open" puts a saved search back into the Explore and campus providers and
   opens the results. "Edit" reopens the editor. "Remove" asks first.
4. Save is disabled while the rent is not a valid amount. The name (60) and the
   search text (200) have the same limits as the table.
5. Failed requests show a message. A 401 says to sign in again. A 403 says that
   only student accounts can save searches.

## Persistence
Saved searches survive an app restart for the active account. The Supabase
table comes from `supabase/migrations/20261220120000_saved_searches.sql`, which
the migration steward deploys. Its row-level security only lets students who
finished role selection use their own rows, whatever the app shows.

## Testing
`test/saved_search_test.dart`, and `supabase/tests/database/` for the policies
(`supabase test db`).
