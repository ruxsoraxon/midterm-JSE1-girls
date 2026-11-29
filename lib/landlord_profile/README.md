# `lib/landlord_profile/`

The landlord profile feature (issue #4): shows a landlord's activity and
student feedback, and explains the trust indicator in plain words.

## Responsibility
Turns a landlord's number of active postings into a short, rule-based
explanation. The explanation is deterministic: the same count always gives the
same text. It is not an AI judgment.

## Files
- `trust_explanation.dart`: `TrustExplanation` (badge, reason, advice) and
  `explainTrust`, which builds it from the active posting count.

## Main flow
1. `explainTrust` receives the active posting count.
2. It asks `LandlordTrustBadge.fromPostingCount` for the badge.
3. It returns the reason and advice that match that badge.

## Dependencies
- Uses: `lib/models/landlord.dart`.
- Used by: the landlord profile screen (added in a later commit).