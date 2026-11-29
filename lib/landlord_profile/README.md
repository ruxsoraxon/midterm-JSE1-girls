# `lib/landlord_profile/`

The landlord profile feature (issue #4): shows a landlord's activity and
student feedback, and explains the trust indicator in plain words.

## Responsibility
Builds and shows one landlord's profile: rating and review count, activity
(active postings, member since), their listings, and a trust indicator with a
deterministic explanation. The explanation is rule-based, not an AI judgment.

## Files
- `trust_explanation.dart`: `TrustExplanation` (badge, reason, advice) and
  `explainTrust`, which builds it from the active posting count.
- `landlord_profile_providers.dart`: `LandlordProfile` (landlord, listings,
  active count, explanation) and `landlordProfileProvider`, a family provider
  keyed by landlord id.
- `landlord_profile_screen.dart`: `LandlordProfileScreen`, with the header,
  feedback card, trust card, listing list and a "not found" state.

## Main flow
1. The `/landlord/:id` route passes the landlord id to `LandlordProfileScreen`.
2. The screen watches `landlordProfileProvider(id)`.
3. The provider reads the landlord and listings from `ListingRepository`,
   counts the available listings, and calls `explainTrust`.
4. The screen only draws the result; no business logic lives in widgets.

## Dependencies
- Uses: `lib/data/listing_repository.dart`, `lib/models/landlord.dart`,
  `lib/models/listing.dart`, `lib/explore/listing_card.dart`, Riverpod.
- Used by: the `/landlord/:id` route in `lib/app.dart`,
  `test/landlord_profile_test.dart` and `test/trust_explanation_test.dart`.