# `lib/listing_details/`

The listing details screen opened from an Explore result.

## Responsibility
Loads one listing by its route ID from the shared listing repository and
displays the listing facts used by the student flow. It also links to that
listing's landlord profile.

## Files
- `listing_details_screen.dart`: renders the listing, an unknown-ID state, and
  the link to the landlord profile and photo gallery.
- `listing_gallery_screen.dart`: student-facing swipeable photo gallery with
  page indicator and thumbnail strip.

## Main flow
1. A student selects a result card in `lib/explore/`.
2. GoRouter passes the listing ID to the `/listings/:id` route.
3. The screen reads the listing from `listingRepositoryProvider`.
4. The landlord action opens `/landlord/:id` with the listing's landlord ID.

## Dependencies
- Uses: `lib/data/listing_repository.dart`, `lib/models/listing.dart`,
  `lib/formatters.dart`, and GoRouter.
- Used by: the route in `lib/app.dart` and navigation widget tests.
