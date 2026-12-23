import '../auth/auth_validators.dart';

class AccountValidators {
  const AccountValidators._();

  static const maxDisplayNameLength = 50;

  static String? validateDisplayName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Name is required.';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters.';
    }
    if (trimmed.length > maxDisplayNameLength) {
      return 'Name must be $maxDisplayNameLength characters or fewer.';
    }
    return null;
  }

  /// Students may leave the phone empty. Landlords must keep one, because
  /// students use it to contact them.
  static String? validatePhone(String? value, {required bool required}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return required ? 'Phone number is required for landlords.' : null;
    }
    return AuthValidators.validatePhone(trimmed);
  }
}
