class ViewingRequestValidators {
  const ViewingRequestValidators._();

  static String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Name is required.';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters.';
    }
    return null;
  }

  static String? validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Phone number is required.';
    }
    final digits = trimmed.replaceAll(RegExp(r'[\s\-()+]'), '');
    if (!RegExp(r'^\d{9,12}$').hasMatch(digits)) {
      return 'Enter a valid phone number, e.g. +998 90 123 45 67.';
    }
    return null;
  }

  static String? validatePreferredTime(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Preferred time is required.';
    }
    if (trimmed.length < 3) {
      return 'Preferred time must be at least 3 characters.';
    }
    return null;
  }
}
