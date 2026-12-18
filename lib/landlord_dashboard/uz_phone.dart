class UzbekPhone {
  const UzbekPhone._();

  static final RegExp _separators = RegExp(r'[\s\-()]');
  static final RegExp _nationalNumber = RegExp(r'^[1-9]\d{8}$');

  static String? normalize(String? input) {
    final cleaned = (input ?? '').replaceAll(_separators, '');
    if (cleaned.isEmpty) {
      return null;
    }

    final String national;
    if (cleaned.startsWith('+')) {
      if (!cleaned.startsWith('+998')) {
        return null;
      }
      national = cleaned.substring(4);
    } else if (cleaned.length == 12 && cleaned.startsWith('998')) {
      national = cleaned.substring(3);
    } else {
      national = cleaned;
    }

    if (!_nationalNumber.hasMatch(national)) {
      return null;
    }
    return '+998$national';
  }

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
