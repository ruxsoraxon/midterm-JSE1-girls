# `lib/landlord_dashboard/`

The landlord side of the app (issue #28): the draft of a room being prepared,
its validation rules, and the dashboard and My listings screens.

## Files
- `listing_draft.dart`: `ListingDraft`, the in-progress listing shared by all
  screens of the flow, and `listingDraftProvider` with the notifier that updates
  each step without losing the others.
- `landlord_listing_validators.dart`: address, Tashkent coordinates, rent in
  UZS, amenities and publish-phone rules.
-  `uz_phone.dart`: `UzbekPhone`, a thin wrapper around `AuthValidators.       normalizePhone`   so the whole app shares one Uzbekistan phone rule (`+998 90 123 45 67`, `998 90 123 45 67`, `00998 …` and the nine-digit local form, saved as `+998901234567`).
- `landlord_listings_repository.dart`: loads and saves a landlord's listings and
  contact phone. Supabase mode uses the REST API with the signed-in token;
  sample mode keeps data in memory.
- `landlord_dashboard_screen.dart`: counts of available and unavailable
  listings, with links to My listings and to create a listing.
- `my_listings_screen.dart`: the signed-in landlord's own listings, grouped as
  available and unavailable, with loading, error and empty states.
- `landlord_only_screen.dart`: the message shown to signed-out visitors and students who open a landlord screen.
- `draft_details_screen.dart`: step 1, the validated form from `lib/listing_form/` filled from and saved into the draft.
- `location_screen.dart`: step 2, street address and typed latitude and longitude, validated for Tashkent.
- `rent_amenities_screen.dart`: step 3, rent, amenities, availability and contact phone; publishing saves the phone on the profile and then the listing.
- `listing_photo_storage.dart`: `ListingPhotoStorage` interface with sample in-memory and Supabase Storage implementations for uploading and deleting listing photos.
- `manage_photos_screen.dart`: owner-only screen to upload, reorder, and remove up to 5 listing photos before reviewing and publishing.

## Main flow
1. The landlord opens the dashboard and starts a new draft or edits a listing.
2. Each step saves into the shared draft, so going back never loses data.
3. Publishing saves the phone on the profile, then the listing.
   The phone is contact information and is never shown as verified.

## Dependencies
- Uses: `lib/auth/`, `lib/data/`, `lib/listing_form/` and `lib/models/`.
- Used by: `lib/app.dart` and `lib/welcome_screen.dart`.