# `lib/`

Application source code.

- `main.dart` starts the app inside Riverpod's `ProviderScope`.
- `app.dart` configures the app shell and named routes.
- `app_theme.dart` is the shared source for Material colors and typography.
- `formatters.dart` contains shared display formatting such as UZS rent.
- `ai/` contains the listing-photo classifier and platform-specific inference setup.
- `welcome_screen.dart` is the initial screen.
- `listing_details/` reads one listing by route ID and links to its landlord.
- `search_results/` is the search-results screen and the sort / campus screen.
- `listing_form/` holds the validated "Post a room" form, its rent parser, validators and submission data class.
- `landlord_dashboard/` holds the landlord side of the app: the shared listing draft, its validation rules, the Uzbekistan phone rule, the listings repository, and the dashboard and My listings screens.

Add feature code in focused subdirectories when those features are implemented;
give each new source directory its own README describing its purpose and flow.
