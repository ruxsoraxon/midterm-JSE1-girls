# `lib/viewing_requests/`

Lets a student ask a landlord to show a room in person, and keeps those
requests for the current session.

## Responsibility
Collects the student's contact details and preferred time for one listing,
validates them, stores the request in memory, and shows the student's requests.
Requests are not saved across restarts and are not sent to a server.

## Files
- `viewing_request.dart`: the request model. It stores the shared listing ID and
  landlord ID, not the whole listing.
- `viewing_request_validators.dart`: required-field and phone-number rules.
- `viewing_request_providers.dart`: Riverpod notifier that holds the request
  list, newest first.
- `viewing_request_form_screen.dart`: the form opened from a listing.
- `viewing_requests_screen.dart`: the request list and its empty state.

## Main flow
1. On a listing's details screen, the student taps "Request a viewing".
2. GoRouter opens `/listings/:id/viewing-request` with the listing ID.
3. The form looks up the listing and validates name, phone and preferred time.
4. A valid submission adds a request to `viewingRequestsProvider`, shows a
   confirmation and opens `/viewing-requests`.
5. The list shows each request with its listing, looked up by listing ID.
   With no requests it explains how to make one.

## Dependencies
- Uses: `lib/data/listing_repository.dart`, `lib/models/listing.dart`,
  Riverpod and GoRouter.
- Used by: routes in `lib/app.dart`, the button in `lib/listing_details/`, and
  the app-bar action in `lib/explore/`.