import '../auth/auth_validators.dart';

const List<String> standardListingAmenities = [
  'Wi-Fi',
  'Air Conditioning',
  'Washing Machine',
  'Furnished',
  'Refrigerator',
  'Heating',
  'Study Desk',
  'Balcony',
];

class LandlordListingValidators {
  const LandlordListingValidators._();

  // Tashkent metropolitan coordinate bounds.
  static const double minTashkentLat = 41.15;
  static const double maxTashkentLat = 41.45;
  static const double minTashkentLng = 69.05;
  static const double maxTashkentLng = 69.48;

  static const int minMonthlyRentUzs = 100000;
  static const int maxMonthlyRentUzs = 100000000;

  static String? validateAddress(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Street address is required.';
    }
    if (trimmed.length < 5) {
      return 'Enter a readable street address (at least 5 characters).';
    }
    return null;
  }

  static String? validateLatitude(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Latitude is required.';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return 'Enter a valid latitude number.';
    }
    if (parsed < minTashkentLat || parsed > maxTashkentLat) {
      return 'Latitude must be within Tashkent ($minTashkentLat to $maxTashkentLat).';
    }
    return null;
  }

  static String? validateLongitude(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Longitude is required.';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return 'Enter a valid longitude number.';
    }
    if (parsed < minTashkentLng || parsed > maxTashkentLng) {
      return 'Longitude must be within Tashkent ($minTashkentLng to $maxTashkentLng).';
    }
    return null;
  }

  static String? validateCoordinates({
    required double? latitude,
    required double? longitude,
  }) {
    if (latitude == null || longitude == null) {
      return 'Select a pin on the map or enter valid Tashkent coordinates.';
    }
    if (latitude < minTashkentLat ||
        latitude > maxTashkentLat ||
        longitude < minTashkentLng ||
        longitude > maxTashkentLng) {
      return 'Coordinates must fall within Tashkent city bounds.';
    }
    return null;
  }

  static int? parseRentUzs(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[\s,_]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }

  static String? validateMonthlyRent(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Monthly rent in UZS is required.';
    }
    final parsed = parseRentUzs(trimmed);
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid monthly rent amount in UZS.';
    }
    if (parsed < minMonthlyRentUzs) {
      return 'Monthly rent must be at least 100,000 UZS.';
    }
    if (parsed > maxMonthlyRentUzs) {
      return 'Enter a realistic monthly rent in UZS.';
    }
    return null;
  }

  static String? validateAmenities(List<String> amenities) {
    if (amenities.isEmpty) {
      return 'Select at least one amenity.';
    }
    return null;
  }

  static String? validatePublishPhone(String? value) {
    return AuthValidators.validatePhone(value);
  }

  static String formatUzs(int amount) {
    final raw = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final remaining = raw.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(' ');
      }
      buffer.write(raw[i]);
    }
    return '${buffer.toString()} UZS';
  }
}
