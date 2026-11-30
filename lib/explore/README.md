# `lib/explore/`

The Explore screen (screen #8 in the midterm plan): the first place a student
browses rooms.

## Responsibility
Shows the sample listings from the listing data source and narrows them with a
basic text search. Selecting a listing opens its details. Filters, sorting and
map results are separate work.

## Files
- `explore_providers.dart`: `exploreQueryProvider` holds the current search
  text, and `exploreListingsProvider` asks `ListingRepository.searchListings`
  for the matching listings.
- `explore_screen.dart`: `ExploreScreen`, the search box, the result list and
  the empty state with a "Clear search" button.
- `listing_card.dart`: `ListingCard` for one listing (photo, title, district,
  rent, availability). Rent formatting comes from `lib/formatters.dart`.

## Main flow
1. The screen reads the listings through `listingRepositoryProvider`; no data
   is written in the widget.
2. Typing in the search box updates `exploreQueryProvider`.
3. `exploreListingsProvider` recomputes and the list shows the matches.
4. Selecting a card passes the listing ID to the named details route.
5. With no matches, the empty state names the search text and offers to clear it.

## Dependencies
- Uses: `lib/data/listing_repository.dart`, `lib/models/listing.dart`, Riverpod.
- Used by: the `/explore` route in `lib/app.dart`,
  `lib/listing_details/listing_details_screen.dart`, and
  `test/explore_screen_test.dart`.
