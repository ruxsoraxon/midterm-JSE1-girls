# `lib/explore/`

The Explore screen (screen #8 in the midterm plan): the first place a student
browses rooms.

## Responsibility
Shows the sample listings from the listing data source and narrows them with a
basic text search. It has no filters, sorting, map or listing details; those
are separate screens.

## Files
- `explore_providers.dart`: `exploreQueryProvider` holds the current search
  text, and `exploreListingsProvider` asks `ListingRepository.searchListings`
  for the matching listings.
- `explore_screen.dart`: `ExploreScreen`, the search box, the result list and
  the empty state with a "Clear search" button.
- `listing_card.dart`: `ListingCard` for one listing (photo, title, district,
  rent, availability) and `formatRentUzs`.

## Main flow
1. The screen reads the listings through `listingRepositoryProvider`; no data
   is written in the widget.
2. Typing in the search box updates `exploreQueryProvider`.
3. `exploreListingsProvider` recomputes and the list shows the matches.
4. With no matches, the empty state names the search text and offers to clear it.

## Dependencies
- Uses: `lib/data/listing_repository.dart`, `lib/models/listing.dart`, Riverpod.
- Used by: the `/explore` route in `lib/app.dart` and
  `test/explore_screen_test.dart`.
