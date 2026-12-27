import '../auth/auth_validators.dart';

/// Phone helpers for the landlord flow. The rule itself lives in
/// [AuthValidators.normalizePhone], so every phone entry point in the app
/// accepts exactly the same Uzbekistan formats.
class UzbekPhone {
  const UzbekPhone._();

  /// Returns +998 and nine digits, or null for an unsupported number.
  static String? normalize(String? input) =>
      AuthValidators.normalizePhone(input);

  static String format(String normalized) {
    if (normalized.length != 13 || !normalized.startsWith('+998')) {
      return normalized;
    }
    return '+998 ${normalized.substring(4, 6)} '
        '${normalized.substring(6, 9)} '
        '${normalized.substring(9, 11)} '
        '${normalized.substring(11, 13)}';
  }

  static String? validate(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Phone number is required.';
    }
    if (normalize(trimmed) == null) {
      return 'Enter an Uzbekistan phone number, e.g. +998 90 123 45 67.';
    }
    return null;
  }
}
