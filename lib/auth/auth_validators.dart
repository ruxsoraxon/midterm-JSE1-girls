class AuthValidators {
  const AuthValidators._();

  static const minPasswordLength = 8;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  // Optional country code (+998, 998 or 00998), then nine digits. The first
  // digit is 2-9 because operator and area codes never start with 0 or 1.
  static final _uzbekPhonePattern = RegExp(r'^(?:(?:\+|00)?998)?([2-9]\d{8})$');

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

  /// A phone is unverified contact info and is never used to sign in.
  ///
  /// Supported Uzbekistan formats (spaces, dashes, dots and parentheses are
  /// ignored):
  /// - International: +998 90 123 45 67, 998 90 123 45 67, 00998 90 123 45 67
  /// - Local, nine digits: 90 123 45 67
  static String? validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Phone number is required for landlords.';
    }
    if (normalizePhone(trimmed) == null) {
      return 'Enter an Uzbekistan number, e.g. +998 90 123 45 67 '
          'or 90 123 45 67.';
    }
    return null;
  }

  /// Returns the number in one canonical form, +998901234567, or null when
  /// it is not a supported Uzbekistan number.
  static String? normalizePhone(String? value) {
    final cleaned = (value ?? '').trim().replaceAll(RegExp(r'[\s\-().]'), '');
    final match = _uzbekPhonePattern.firstMatch(cleaned);
    if (match == null) {
      return null;
    }
    return '+998${match.group(1)}';
  }
}
