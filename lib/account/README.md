# `lib/account/`

Profile setup and account settings for the signed-in person.

## Files
- `account_validators.dart`: display name rules, and the phone rule (required
  for landlords, optional for students).
- `account_providers.dart`: `accountProfileProvider`, which loads the profile.
- `profile_setup_screen.dart`: shown after role selection; confirms the
  display name.
- `account_settings_screen.dart`: shows the email and role (read-only), edits
  the display name and phone, and signs out after a confirmation.
- `signed_out_notice.dart`: what these screens show when nobody is signed in.

## Rules
- Phones are Uzbekistan numbers only, saved as +998 and nine digits through
  `AuthValidators.normalizePhone`. They are never verified and never used to
  sign in.
- A landlord cannot remove their phone; a student can.
- The role is shown read-only. Changing it is out of scope.