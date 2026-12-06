import 'package:flutter_test/flutter_test.dart';

import 'package:real_landlords_for_students/listing_form/listing_form_validators.dart';
import 'package:real_landlords_for_students/listing_form/rent_parser.dart';

void main() {
  group('parseRentUzs', () {
    test('reads plain digits and ignores spaces', () {
      expect(parseRentUzs('3500000'), 3500000);
      expect(parseRentUzs(' 3 500 000 '), 3500000);
    });

    test('reads millions written with a dot or a comma', () {
      expect(parseRentUzs('3.5M'), 3500000);
      expect(parseRentUzs('3,5m'), 3500000);
      expect(parseRentUzs('2M'), 2000000);
      expect(parseRentUzs('1.75M'), 1750000);
      expect(parseRentUzs('0.5M'), 500000);
    });

    test('returns null for anything else', () {
      expect(parseRentUzs(null), isNull);
      expect(parseRentUzs(''), isNull);
      expect(parseRentUzs('abc'), isNull);
      expect(parseRentUzs('-100'), isNull);
      expect(parseRentUzs('3.5'), isNull);
      expect(parseRentUzs('M'), isNull);
      expect(parseRentUzs('3.5MM'), isNull);
      expect(parseRentUzs('1.1234567M'), isNull);
    });
  });

  group('ListingFormValidators', () {
    test('rent is required when empty', () {
      expect(
        ListingFormValidators.validateMonthlyRent(null),
        'Monthly rent is required.',
      );
      expect(
        ListingFormValidators.validateMonthlyRent('   '),
        'Monthly rent is required.',
      );
    });

    test('rent rejects text, negatives and decimals without M', () {
      const message =
          'Enter the rent in UZS: digits (3500000) or millions (3.5M).';
      expect(ListingFormValidators.validateMonthlyRent('abc'), message);
      expect(ListingFormValidators.validateMonthlyRent('-100'), message);
      expect(ListingFormValidators.validateMonthlyRent('3.5'), message);
    });

    test('rent rejects zero and absurdly high values', () {
      expect(
        ListingFormValidators.validateMonthlyRent('0'),
        'Rent must be above 0.',
      );
      expect(
        ListingFormValidators.validateMonthlyRent('0M'),
        'Rent must be above 0.',
      );
      expect(
        ListingFormValidators.validateMonthlyRent('2000000000'),
        'Rent looks too high. Check the amount.',
      );
    });

    test('rent accepts digits and millions', () {
      expect(ListingFormValidators.validateMonthlyRent('3500000'), isNull);
      expect(ListingFormValidators.validateMonthlyRent('3.5M'), isNull);
    });

    test('address is required and has a minimum length', () {
      expect(
        ListingFormValidators.validateAddress(null),
        'Address is required.',
      );
      expect(
        ListingFormValidators.validateAddress('   '),
        'Address is required.',
      );
      expect(
        ListingFormValidators.validateAddress('abcd'),
        'Address must be at least 5 characters.',
      );
      expect(ListingFormValidators.validateAddress('Amir Temur, 19'), isNull);
    });

    test('description is required and has minimum and maximum lengths', () {
      expect(
        ListingFormValidators.validateDescription(''),
        'Description is required.',
      );
      expect(
        ListingFormValidators.validateDescription('short'),
        'Description must be at least 10 characters.',
      );
      expect(
        ListingFormValidators.validateDescription('a' * 301),
        'Description must be at most 300 characters.',
      );
      expect(
        ListingFormValidators.validateDescription('2 rooms, 2 students'),
        isNull,
      );
    });
  });
  group('Core listing detail validators', () {
    test('title is required and has minimum and maximum lengths', () {
      expect(ListingFormValidators.validateTitle(null), 'Title is required.');
      expect(
        ListingFormValidators.validateTitle('abc'),
        'Title must be at least 5 characters.',
      );
      expect(
        ListingFormValidators.validateTitle('a' * 81),
        'Title must be at most 80 characters.',
      );
      expect(ListingFormValidators.validateTitle('Bright 2-room flat'), isNull);
    });

    test('district is required and has a minimum length', () {
      expect(
        ListingFormValidators.validateDistrict('  '),
        'District is required.',
      );
      expect(
        ListingFormValidators.validateDistrict('Ab'),
        'District must be at least 3 characters.',
      );
      expect(ListingFormValidators.validateDistrict('Chilonzor'), isNull);
    });

    test('room count must be a whole number from 1 to 10', () {
      const message = 'Enter a number of rooms between 1 and 10.';
      expect(
        ListingFormValidators.validateRoomCount(''),
        'Number of rooms is required.',
      );
      expect(ListingFormValidators.validateRoomCount('0'), message);
      expect(ListingFormValidators.validateRoomCount('11'), message);
      expect(ListingFormValidators.validateRoomCount('two'), message);
      expect(ListingFormValidators.validateRoomCount('2.5'), message);
      expect(ListingFormValidators.validateRoomCount('2'), isNull);
    });

    test('property type must be one of the listed types', () {
      expect(
        ListingFormValidators.validatePropertyType(null),
        'Choose a property type.',
      );
      expect(
        ListingFormValidators.validatePropertyType('Castle'),
        'Choose a property type from the list.',
      );
      expect(ListingFormValidators.validatePropertyType('Apartment'), isNull);
    });
  });
}
