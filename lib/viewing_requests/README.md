# `lib/viewing_requests/`

Lets a signed-in student request a room viewing and review submitted requests.

## Responsibility

The contact screen validates the student's name and preferred time, reuses the
phone number saved to the student's profile, and submits the request through
`ContactRepository`. Supabase mode stores requests in `public.viewing_requests`
and reloads them for the signed-in student; sample mode keeps them in memory.

## Files

- `viewing_request.dart`: the request model.
- `viewing_request_providers.dart`: loads the current student's requests.
- `viewing_requests_screen.dart`: renders loading, error, empty, and request-list
  states.
- `viewing_request_validators.dart`: name, phone, and preferred-time rules.

## Main flow

1. On a listing's details screen, the student taps "Request a viewing".
2. The contact screen opens with the listing ID and requires sign-in.
3. The student submits a valid name, profile phone, and preferred time.
4. The request is saved remotely in Supabase mode, then the app opens
   `/viewing-requests`.
5. That screen reloads requests from the database, so they remain visible after
   the app restarts.

## Dependencies

- Uses: `lib/data/contact_repository.dart`, `lib/data/listing_repository.dart`,
  and `lib/listing_details/contact_landlord_screen.dart`.
- Used by: routes in `lib/app.dart` and the listing-details action.
