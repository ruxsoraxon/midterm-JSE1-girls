# `lib/explore/`

The Explore screen (screen #8 in the midterm plan): the first place a student
browses rooms.

## Responsibility
Shows the sample listings from the listing data source and narrows them with a
text search, a maximum monthly rent and one audience category. Selecting a
listing opens its details. "See results" opens the separate search-results
screen in `lib/search_results/`, which adds sorting and campus distance. Map
results are separate work.

## Files
- `explore_providers.dart`: `exploreQueryProvider` holds the search text,
  `exploreMaxRentProvider` the rent limit (`null` = no limit) and
  `exploreAudienceProvider` the selected category (`null` = all categories).
  `exploreListingsProvider` asks `ListingRepository.searchListings` for the
  matching listings.
- `explore_screen.dart`: `ExploreScreen`, the search box, a "Filters" section
  (the single "Clear filters" action, the rent field with a UZS / Millions
  unit menu, and the three audience chips), the result list and the empty state
  with a "Clear search" button.
- `listing_card.dart`: `ListingCard` for one listing (photo, title, district,
  rent, availability). Rent formatting comes from `lib/formatters.dart`.

## Main flow
1. The screen reads the listings through `listingRepositoryProvider`; no data
   is written in the widget.
2. Typing in the search box, typing a rent limit (full UZS, or millions when "Millions" is selected) or
   tapping an audience chip updates its provider. Tapping the selected chip
   again deselects it; with no chip selected every category is shown.
   While the rent is not a valid amount, the last valid limit stays applied, the
   error names it, and "See results" is disabled. Only an empty field means no
   limit.
3. `exploreListingsProvider` recomputes and the list shows the matches.
   "Clear filters" resets rent and audience only, so the text search stays.
4. Selecting a card passes the listing ID to the named details route.
5. With no matches, the empty state names the search text and/or says the
   filters match nothing. "Clear filters" stays in the Filters section.

## Dependencies
- Uses: `lib/data/listing_repository.dart`, `lib/models/listing.dart`, Riverpod.
- Used by: the `/explore` route in `lib/app.dart`,
  `lib/listing_details/listing_details_screen.dart`, and
  `test/explore_screen_test.dart`, `test/explore_filters_test.dart`.