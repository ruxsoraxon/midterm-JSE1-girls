class AuthValidators {
  const AuthValidators._();

  static const minPasswordLength = 8;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email is required.';
    }
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  /// Sign-in only checks that something was typed. The server decides
  /// whether the password is correct.
  static String? validateSignInPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    return null;
  }

  /// Sign-up enforces a minimum length.
  static String? validateNewPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    if (value.length < minPasswordLength) {
      return 'Password must be at least $minPasswordLength characters.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != password) {
      return 'Passwords do not match.';
    }
    return null;
  }

  /// Only landlords are asked for a phone. It is unverified contact info and
  /// is never used to sign in.
  static String? validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Phone number is required for landlords.';
    }
    final digits = trimmed.replaceAll(RegExp(r'[\s\-()+]'), '');
    if (!RegExp(r'^\d{9,12}$').hasMatch(digits)) {
      return 'Enter a valid phone number, e.g. +998 90 123 45 67.';
    }
    return null;
  }
}
