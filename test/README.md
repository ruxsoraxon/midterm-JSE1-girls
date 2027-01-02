# `test/`

Focused Flutter unit and widget tests. Keep tests close to the app behavior they
protect; the current widget test verifies that the app shell renders its welcome
screen.

- `listing_form_screen_test.dart` covers the Post a room form screen: required errors, bad rent, and valid submissions.
- `listing_form_rules_test.dart` covers the rent parser and the field validators.
- `listing_photo_classifier_test.dart` covers Teachable Machine label parsing.
- `app_navigation_test.dart` covers Explore, listing details, landlord profile,
  and the listing form preview routes.
- `listing_details_test.dart` covers populated and unknown listing details.
- `listing_repository_test.dart` covers sample repository behavior and the full sample campus catalog.
- `listing_preview_screen_test.dart` covers preview data and the unavailable state.
- `viewing_requests_test.dart` covers viewing request validation, listing-to-contact navigation, submission, and the request list's empty state.
- `landlord_routes_test.dart` covers active landlord listings, trust explanation, review submission and aggregation, and private report access.
- `landlord_feedback_repository_test.dart` covers authenticated Supabase review and report requests and reporter-scoped report reads.
- The profile, review, and report suites also cover hosted UUID profile lookup,
  duplicate report blocking, and network/REST submission failures.
- `contact_repository_test.dart` covers submitting and loading viewing requests through Supabase.
- `auth_test.dart` covers sign-up, sign-in, role selection and the signed-in Welcome entry points with a fake auth service.
- `landlord_dashboard_test.dart` covers the Uzbekistan phone rule, the landlord listing validators, the shared listing draft, and ownership filtering of My listings.
- `landlord_flow_test.dart` covers the location and rent steps (invalid input, moving back and forward, publishing) and the landlord-only gate.
- `account_validators_test.dart` covers the profile validators, profile data in the fake service and the shared phone rule.
- `account_recovery_test.dart` covers password reset and resending the confirmation email.
- `profile_setup_test.dart` covers the profile setup screen.
- `account_settings_test.dart` covers the settings screen, phone saving and sign-out.
- `account_entry_points_test.dart` covers the Welcome button and the account menu.