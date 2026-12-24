# `lib/search_results/`

The search-results screen and the sort screen for Explore (issue #32).

## Responsibility
Shows the listings that match the current Explore search and filters in their
own screen, lets the student sort them, and lets them pick a supported campus
to see the approximate straight-line distance to each located listing.

## Files
- `search_results_providers.dart`:
  - `searchSortProvider` is the chosen sort (default newest first).
  - `selectedCampusProvider` is the chosen campus (`null` = none).
  - `effectiveSearchSortProvider` is the sort actually applied: "Nearest first"
    needs a campus, so without one it falls back to newest first.
  - `searchResultsProvider` takes `exploreListingsProvider` (the Explore query,
    rent and audience filters) and applies the sort and campus.
- `search_results_screen.dart`: `SearchResultsScreen`. A "Sort" button in the
  app bar opens the sort screen. Below it are the active query and filters as
  chips, the current sort and campus ("Distance from" with the university name
  in bold), and the list. It has separate loading, error (with Retry)
  and empty states.
- `results_view_toggle.dart`: `ResultsViewToggle`, the List / Map choice shown at
  the top of both the results list and the map.
- `campus_picker.dart`: `CampusPicker`, the campus dropdown with its loading
  and retry states, shared by the sort screen, the Filters route and the
  saved-search editor.
- `sort_results_screen.dart`: `SortResultsScreen`. It offers the four sorts and
  the campus choice as one dropdown (type to filter by university or campus
  name, "No campus" is always offered) with the campuses from
  `loadCampusesProvider`, which are in alphabetical order. Choices apply at once; "Show results" goes back.

The sorting and distance logic is not in widgets. It lives in
`lib/data/listing_sort.dart` (`sortListings`, `straightLineDistanceKm`).

## Main flow
1. On Explore, "See results" (or the keyboard search action) opens
   `/explore/results` (`search-results`).
2. "Sort" opens `/explore/results/sort` (`sort-results`).
3. Newest: most recent first. Rent low to high: cheapest first. Rent high to
   low: most expensive first. Nearest: closest to the selected campus first;
   listings without coordinates come last and show no distance.
4. The sort and campus are kept in app-level providers, so they are still
   selected when the student comes back to the results.
5. Selecting a result opens the existing `listing-details` route with its ID.

## Dependencies
- Uses: `lib/explore/` (query and filter providers, `ListingCard`),
  `lib/data/` (`loadListingsProvider`, `loadCampusesProvider`, `listing_sort`),
  Riverpod and go_router.
- Used by: the two routes in `lib/app.dart`, and the "See results" button in
  `lib/explore/explore_screen.dart`.
- Tests: `test/search_results_test.dart`, `test/listing_sort_test.dart`.