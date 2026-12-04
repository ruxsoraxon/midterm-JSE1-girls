import 'listing_form_data.dart';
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

  static String? validateTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Title is required.';
    }
    if (trimmed.length < 5) {
      return 'Title must be at least 5 characters.';
    }
    if (trimmed.length > 80) {
      return 'Title must be at most 80 characters.';
    }
    return null;
  }

  static String? validateDistrict(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'District is required.';
    }
    if (trimmed.length < 3) {
      return 'District must be at least 3 characters.';
    }
    return null;
  }

  static String? validateRoomCount(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Number of rooms is required.';
    }
    final rooms = int.tryParse(trimmed);
    if (rooms == null || rooms < 1 || rooms > 10) {
      return 'Enter a number of rooms between 1 and 10.';
    }
    return null;
  }

  static String? validatePropertyType(String? value) {
    if (value == null || value.isEmpty) {
      return 'Choose a property type.';
    }
    if (!listingPropertyTypes.contains(value)) {
      return 'Choose a property type from the list.';
    }
    return null;
  }
}
