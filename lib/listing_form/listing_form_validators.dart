import 'rent_parser.dart';

class ListingFormValidators {
  const ListingFormValidators._();

  static const int maxMonthlyRentUzs = 1000000000;

  static String? validateAddress(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Address is required.';
    }
    if (trimmed.length < 5) {
      return 'Address must be at least 5 characters.';
    }
    return null;
  }

  static String? validateMonthlyRent(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Monthly rent is required.';
    }
    final rent = parseRentUzs(trimmed);
    if (rent == null) {
      return 'Enter the rent in UZS: digits (3500000) or millions (3.5M).';
    }
    if (rent <= 0) {
      return 'Rent must be above 0.';
    }
    if (rent > maxMonthlyRentUzs) {
      return 'Rent looks too high. Check the amount.';
    }
    return null;
  }

  static String? validateDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Description is required.';
    }
    if (trimmed.length < 10) {
      return 'Description must be at least 10 characters.';
    }
    if (trimmed.length > 300) {
      return 'Description must be at most 300 characters.';
    }
    return null;
  }
}
