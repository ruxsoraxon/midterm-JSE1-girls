# `lib/search_filters/`

The Filters route (`/explore/filters`).

## Responsibility
A screen for editing the search state that already exists: the Explore text
query, maximum rent and audience filters (#19) and the selected campus (#32).
It has no filter state of its own. Apply writes its draft to those providers
and goes back to the results; leaving without Apply changes nothing.

## Files
- `filters_screen.dart`: `FiltersScreen`.
- `rent_limit_field.dart`: `RentLimitField`, the maximum-rent input with a UZS
  / Millions menu. It reports the limit in UZS, and separately whether the input
  is valid, because null means "no limit".
- `audience_chips.dart`: `AudienceChips`, the three audience chips (no "All").

## Main flow
1. Open it from the results or the map ("Filters"). Its app bar has a
   "Saved searches" button that opens the Search preferences route.
2. Edit the text, rent, audience and campus. The campus uses the shared
   `CampusPicker` from `lib/search_results/`.
3. "Apply" saves and returns. "Clear filters" drops the rent and audience
   filters and returns; the text search and the campus are kept, as on Explore.
4. Opening a saved search from here replaces the draft on return, even when it
   equals the search that was already applied. Coming back without opening one
   keeps the draft.
5. While the rent is not a valid amount, Apply is disabled.

## Testing
`test/filters_screen_test.dart`.
