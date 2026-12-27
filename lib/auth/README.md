# `lib/auth/`

Email and password sign-up and sign-in, and student/landlord role selection.
Phone numbers are never used to sign in; a landlord's phone is collected only
on the role screen, as unverified contact info.

## Files
- `auth_models.dart`: `UserRole`, `AuthSession` and `AuthFailure`.
- `auth_service.dart`: the `AuthService` interface the screens depend on.
- `supabase_auth_service.dart`: Supabase Auth (REST) and the profiles table.
- `fake_auth_service.dart`: in-memory service for tests and sample mode.
- `auth_providers.dart`: `authServiceProvider`, the session notifier and the
  role provider.
- `auth_validators.dart`: email, password and phone rules.
- `auth_messages.dart`: user-facing text for each failure reason.
- `auth_navigation.dart`: where a signed-in account goes next.
- `sign_in_screen.dart`, `sign_up_screen.dart`, `role_selection_screen.dart`.
- `session_store.dart`, `shared_preferences_session_store.dart`, `password_form_field.dart`.
- `forgot_password_screen.dart`: starts a password reset by email.
- `resend_confirmation_button.dart`: sends the confirmation email again.

## Main flow
1. Sign up with email and password. If Supabase requires email confirmation,
   the screen asks the person to check their email.
2. Choose student or landlord. A landlord also gives a phone number. The role
   is saved on the profile.
3. Students go to Explore. Landlords go to their own landlord profile, using
   the authenticated account ID.
4. Sign-in sends anyone who never finished the role step back to it (for example after confirming their email later).

## Testing
Tests override `authServiceProvider` with `FakeAuthService`, so no live
credentials are needed. Sessions are kept in memory only and are lost when
the app restarts.