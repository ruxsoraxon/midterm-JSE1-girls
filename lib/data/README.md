# `lib/data/`

Repository and backend-access code shared by app features.

- `listing_repository.dart` contains the in-memory sample repository used by
  widget tests and the explicitly selected sample-data mode.
- `supabase_listing_repository.dart` contains the Supabase REST client, public
  listing/detail/campus reads, database-to-Dart mapping, and Riverpod providers.

Run the app against the local sample fixtures with the default
`APP_DATA_MODE=sample`. To use Supabase, pass `APP_DATA_MODE=supabase`,
`SUPABASE_URL`, and `SUPABASE_PUBLISHABLE_KEY` as Dart defines. Never pass a
secret/service-role key to Flutter.

Network-backed providers expose loading, error, and retry states. Tests inject
an HTTP mock client and do not require the shared Supabase project.
