# `lib/listing_form/`

The validated "Post a room" form from the midterm plan (screen #5).

## Responsibility
Collects the details a landlord types in to add a room, checks every field, and
hands the valid result to the caller. It does not save or send anything yet.
The map pin and photo picker from the plan are not part of this folder.

## Files
- `listing_form_data.dart`: `ListingFormAudience` (students welcome, girls,
  boys) and the immutable `ListingFormData` with address, monthly rent in UZS,
  audience and description.
- `rent_parser.dart`: `parseRentUzs`, a pure function that turns `3500000` or
  `3.5M` into whole UZS, or returns `null` when the text is not a rent.
- `listing_form_validators.dart`: one validator per text field. Each returns an
  error message or `null` when the input is valid.
- `create_listing_form_screen.dart`: `CreateListingFormScreen`, the Flutter
  `Form` that shows inline errors, has a dropdown for who the room is for
  (students welcome by default) and calls `onSubmitted` with a
  `ListingFormData` when every field is valid.
- `listing_preview_screen.dart`: displays the submitted form data for review;
  when opened from the landlord photo flow, validates and publishes the listing
  and links to the published listing details.
- `listing_photo_image.dart`: shared widget that renders `sample://`, `http(s)://`,
  and `assets/` listing photo URLs with a placeholder fallback.

## Main flow
1. The landlord fills in address, rent, audience and description.
2. Tapping Submit runs the validators in `ListingFormValidators`. The rent
   validator uses `parseRentUzs`.
3. If any field is invalid, its error message appears and nothing is submitted.
4. If all fields are valid, the screen builds a `ListingFormData` and passes it
   to `onSubmitted`. In the app, the callback opens the preview; standalone
   callers without a callback get a snackbar.

## Dependencies
- Uses: Flutter Material widgets (`package:flutter/material.dart`).
- Used by: `test/listing_form_screen_test.dart` and
  `test/listing_form_rules_test.dart`. `lib/app.dart` opens the preview route
  with the returned data. Publishing through the shared listing repository is
  later work.
