import 'auth_models.dart';

String authFailureMessage(AuthFailureReason reason) => switch (reason) {
  AuthFailureReason.invalidCredentials => 'Incorrect email or password.',
  AuthFailureReason.emailAlreadyRegistered =>
    'An account with this email already exists. Try signing in instead.',
  AuthFailureReason.emailNotConfirmed =>
    'Please confirm your email first. Check your inbox for the link.',
  AuthFailureReason.weakPassword =>
    'That password is too weak. Try a longer one with letters and numbers.',
  AuthFailureReason.rateLimited =>
    'Too many emails were sent. Please wait a few minutes and try again.',
  AuthFailureReason.network =>
    'Could not reach the server. Check your connection and try again.',
  AuthFailureReason.unknown => 'Something went wrong. Please try again.',
};
