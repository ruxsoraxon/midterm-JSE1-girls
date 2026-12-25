# `lib/landlord_profile/`

The landlord profile feature (issue #4): shows a landlord's activity and
student feedback, with routes for active listings, the trust explanation,
reviews, writing a review, and reporting a listing.

## Responsibility
Builds and shows a landlord profile and its linked routes. The displayed
rating and count are derived from visible reviews; they are not stored as
duplicate landlord aggregates. Trust is explained by the existing deterministic
active-posting-count rule, not an AI judgment.

## Files
- `trust_explanation.dart`: `TrustExplanation` (badge, reason, advice) and
  `explainTrust`, which builds it from the active posting count.
- `landlord_profile_providers.dart`: `LandlordProfile` (landlord, listings,
  active count, explanation) and `landlordProfileProvider`, a family provider
  keyed by landlord id.
- `landlord_profile_screen.dart`: `LandlordProfileScreen`, with the header,
  review-derived feedback, trust preview, links and a "not found" state.
- `active_landlord_listings_screen.dart`: only published, available listings
  for the selected landlord, linked to the existing details route.
- `trust_explanation_screen.dart`: explains count thresholds and limitations.
- `landlord_reviews_screen.dart` and `write_landlord_review_screen.dart`:
  public feedback list and student-only, one-per-landlord submission flow.
- `../listing_details/report_listing_screen.dart`: student-only private reports
  and each reporter's own moderation status.
- `../data/landlord_feedback_repository.dart`: sample-mode storage and the
  authenticated Supabase review/report contract.

## Main flow
1. `/landlord/:id` shows the profile and links to the four landlord routes.
2. The listings route reads public listings (published and available only).
3. Trust is calculated by `explainTrust` from that same active listing set.
4. Reviews are public; submissions require a student session and are unique
   per landlord. Ratings and counts come from the fetched reviews.
5. Reports are visible only to their submitting student; the client cannot
   change moderation status.

## Dependencies
- Uses: `lib/data/listing_repository.dart`,
  `lib/data/landlord_feedback_repository.dart`, `lib/models/landlord.dart`,
  `lib/models/listing.dart`, `lib/explore/listing_card.dart`, Riverpod.
- Used by: the `/landlord/:id` route in `lib/app.dart`,
  the five additional feature routes, and the focused landlord-profile tests.