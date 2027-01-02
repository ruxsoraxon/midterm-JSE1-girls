# Supabase

This directory contains the local development configuration, versioned SQL
migrations, and deterministic seed data for the shared development project.
Do not make schema-only Dashboard changes.

## Local setup

Install the Supabase CLI and Docker, then run:

```powershell
supabase start
supabase db reset
supabase status
```

On Windows without Scoop, you can invoke the CLI without adding a Node
dependency to this Flutter repository (Node.js 20 or newer):

```powershell
npx --yes supabase@3.7.0 start
npx --yes supabase@3.7.0 db reset
npx --yes supabase@3.7.0 status
```

The local Auth email service writes messages to the local Mailpit UI; no
message is sent externally. The checked-in `config.toml` enables email
confirmation for local flow testing.

Run the Flutter app against local Supabase with the local URL and publishable
key reported by `supabase status`:

```powershell
flutter run --dart-define=APP_DATA_MODE=supabase --dart-define=SUPABASE_URL=http://127.0.0.1:54321 --dart-define=SUPABASE_PUBLISHABLE_KEY=LOCAL_PUBLISHABLE_KEY
```

For hosted development, use the project's URL and **publishable** key in the
same Dart defines. Publishable keys are intended for clients; never use the
secret/service-role key in Flutter. `.env.example` documents the values but is
not automatically loaded by Flutter.

## Schema and data

- `migrations/` is the canonical schema history.
- `20261213130100_tashkent_campus_catalog.sql` adds the union of the campus
  catalogs already used by the app, the original seed, the reviewed campus
  SQL, and the supported-institution list. It is shared reference data applied
  through migrations, not local-only test data.
- `seed.sql` adds non-login sample Auth identities, landlord/student profiles,
  and varied published, unavailable, and unpublished listings for local
  development. It is not deployed to the hosted project and its credentials
  must not be used to sign in.
- Users choose student or landlord themselves; there is no approval step, and
  students judge landlords by the trust badge (active posting count). Landlord
  profiles require a phone number, stored as unverified contact info.
- Only the migration steward deploys reviewed migrations to the shared hosted
  project. Teammates use local environment configuration and personal Auth
  accounts; do not share dashboard credentials.
- OpenStreetMap coordinates are approximate points. Retain the source links
  and OSM attribution; review ODbL obligations before redistributing derived
  data.
- The in-memory sample-mode campus catalog mirrors the migration. Keep the two
  lists aligned when changing supported campuses.

## Access and testing

Public listing reads use the `public_listings` view and exclude private profile
phone numbers. The `get_listing_contact_phone` RPC is authenticated and returns
a landlord's phone only for a published listing. Do not expose report data or
service credentials in the client.

Landlord reviews are read through `public_landlord_reviews`; review inserts are
student-only and unique per landlord/student. `listing_reports` is private to
the submitting student, and the client has no permission to update moderation
status. Apply the review/report feature migration before running those flows.
The listing-report migration de-duplicates existing
`(reporter_id, listing_id)` rows and adds a database unique constraint, so
repeated report submissions are rejected even if the UI is reopened or
multiple requests race.

Flutter repository tests use an injected mock HTTP client. Supabase policy
changes should also be checked locally with anonymous and authenticated test
identities before the steward deploys them. `tests/database/` has pgTAP tests
for the saved-search policies (student, landlord, account without a role and
anonymous); run them with `supabase test db` after `supabase start`. Normal Flutter tests do not depend
on the shared project.
