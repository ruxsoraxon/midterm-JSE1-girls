import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';
import 'package:real_landlords_for_students/landlord_dashboard/landlord_listing_validators.dart';
import 'package:real_landlords_for_students/landlord_dashboard/landlord_listings_repository.dart';
import 'package:real_landlords_for_students/landlord_dashboard/listing_draft.dart';
import 'package:real_landlords_for_students/landlord_dashboard/uz_phone.dart';
import 'package:real_landlords_for_students/models/listing.dart';

Listing _listing(
  String id, {
  required String landlordId,
  bool available = true,
  DateTime? createdAt,
}) {
  return Listing(
    id: id,
    landlordId: landlordId,
    title: 'Room $id',
    description: 'A quiet room near the university.',
    district: 'Chilonzor',
    address: 'St. Movarounnahr, 24',
    monthlyRentUzs: 3500000,
    roomCount: 2,
    propertyType: 'Apartment',
    amenities: const ['Wi-Fi'],
    photoUrls: const [],
    isAvailable: available,
    createdAt: createdAt ?? DateTime(2026, 12, 1),
    latitude: 41.3407,
    longitude: 69.2878,
  );
}

Future<ProviderContainer> _signedIn(UserRole role) async {
  final container = ProviderContainer(
    overrides: [authServiceProvider.overrideWithValue(FakeAuthService())],
  );
  addTearDown(container.dispose);
  final notifier = container.read(authSessionProvider.notifier);
  await notifier.signUp(email: 'ali@example.com', password: 'secret123');
  await notifier.selectRole(
    role: role,
    phone: role == UserRole.landlord ? '+998901234567' : null,
  );
  return container;
}

void main() {
  group('UzbekPhone', () {
    test('accepts the supported formats and normalizes them', () {
      expect(UzbekPhone.normalize('+998 90 123 45 67'), '+998901234567');
      expect(UzbekPhone.normalize('998 90 123 45 67'), '+998901234567');
      expect(UzbekPhone.normalize('90 123 45 67'), '+998901234567');
    });

    test('rejects numbers that are not Uzbekistan numbers', () {
      expect(UzbekPhone.normalize('12345678'), isNull);
      expect(UzbekPhone.normalize('1234567890'), isNull);
      expect(UzbekPhone.normalize('+7 900 123 45 67'), isNull);
      expect(UzbekPhone.normalize('abc'), isNull);
      expect(UzbekPhone.normalize(''), isNull);
    });

    test('validate explains what is wrong', () {
      expect(UzbekPhone.validate('  '), 'Phone number is required.');
      expect(
        UzbekPhone.validate('123456789012'),
        'Enter an Uzbekistan phone number, e.g. +998 90 123 45 67.',
      );
      expect(UzbekPhone.validate('90 123 45 67'), isNull);
    });
  });

  group('LandlordListingValidators', () {
    test('address is required and readable', () {
      expect(
        LandlordListingValidators.validateAddress(''),
        'Street address is required.',
      );
      expect(
        LandlordListingValidators.validateAddress('abcd'),
        'Enter a readable street address (at least 5 characters).',
      );
      expect(
        LandlordListingValidators.validateAddress('Amir Temur 19'),
        isNull,
      );
    });

    test('coordinates must be numbers inside Tashkent', () {
      expect(
        LandlordListingValidators.validateLatitude(''),
        'Latitude is required.',
      );
      expect(
        LandlordListingValidators.validateLatitude('abc'),
        'Enter a valid latitude number.',
      );
      expect(
        LandlordListingValidators.validateLatitude('50'),
        'Latitude must be within Tashkent (41.15 to 41.45).',
      );
      expect(LandlordListingValidators.validateLatitude('41.34'), isNull);
      expect(
        LandlordListingValidators.validateLongitude('70'),
        'Longitude must be within Tashkent (69.05 to 69.48).',
      );
      expect(LandlordListingValidators.validateLongitude('69.3'), isNull);
      expect(
        LandlordListingValidators.validateCoordinates(
          latitude: null,
          longitude: 69.3,
        ),
        'Select a pin on the map or enter valid Tashkent coordinates.',
      );
      expect(
        LandlordListingValidators.validateCoordinates(
          latitude: 41.34,
          longitude: 41.34,
        ),
        'Coordinates must fall within Tashkent city bounds.',
      );
      expect(
        LandlordListingValidators.validateCoordinates(
          latitude: 41.34,
          longitude: 69.3,
        ),
        isNull,
      );
    });

    test('rent is required, numeric and within a realistic range', () {
      expect(
        LandlordListingValidators.validateMonthlyRent(''),
        'Monthly rent in UZS is required.',
      );
      expect(
        LandlordListingValidators.validateMonthlyRent('abc'),
        'Enter a valid monthly rent amount in UZS.',
      );
      expect(
        LandlordListingValidators.validateMonthlyRent('0'),
        'Enter a valid monthly rent amount in UZS.',
      );
      expect(
        LandlordListingValidators.validateMonthlyRent('50000'),
        'Monthly rent must be at least 100,000 UZS.',
      );
      expect(
        LandlordListingValidators.validateMonthlyRent('200000000'),
        'Enter a realistic monthly rent in UZS.',
      );
      expect(LandlordListingValidators.validateMonthlyRent('3500000'), isNull);
      expect(LandlordListingValidators.validateMonthlyRent('3.5M'), isNull);
    });

    test('at least one amenity is required', () {
      expect(
        LandlordListingValidators.validateAmenities([]),
        'Select at least one amenity.',
      );
      expect(LandlordListingValidators.validateAmenities(['Wi-Fi']), isNull);
    });

    test('the publish phone uses the Uzbekistan rule', () {
      expect(
        LandlordListingValidators.validatePublishPhone('123456789012'),
        'Enter an Uzbekistan phone number, e.g. +998 90 123 45 67.',
      );
      expect(
        LandlordListingValidators.validatePublishPhone('+998 90 123 45 67'),
        isNull,
      );
    });

    test('formatUzs groups the digits', () {
      expect(LandlordListingValidators.formatUzs(3500000), '3 500 000 UZS');
      expect(LandlordListingValidators.formatUzs(100000), '100 000 UZS');
      expect(LandlordListingValidators.formatUzs(999), '999 UZS');
    });
  });

  group('listingDraftProvider', () {
    test('a new draft has sensible defaults', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final draft = container.read(listingDraftProvider);

      expect(draft.title, '');
      expect(draft.propertyType, 'Apartment');
      expect(draft.roomCount, 1);
      expect(draft.isEditing, isFalse);
      expect(draft.hasValidCoordinates, isFalse);
    });

    test('moving to the next step keeps what the earlier steps saved', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(listingDraftProvider.notifier);

      notifier.updateDetails(
        title: '  Bright room  ',
        description: 'Quiet apartment near the university.',
        district: 'Chilonzor',
        propertyType: 'Apartment',
        roomCount: 2,
        audience: ListingAudience.girls,
        photos: const [],
      );
      notifier.updateLocation(
        address: 'St. Movarounnahr, 24',
        latitude: 41.3407,
        longitude: 69.2878,
      );
      notifier.updateRentAndAmenities(
        monthlyRentUzs: 3500000,
        amenities: ['Wi-Fi'],
        isAvailable: true,
        contactPhone: ' +998901234567 ',
      );

      final draft = container.read(listingDraftProvider);
      expect(draft.title, 'Bright room');
      expect(draft.audience, ListingAudience.girls);
      expect(draft.address, 'St. Movarounnahr, 24');
      expect(draft.latitude, 41.3407);
      expect(draft.hasValidCoordinates, isTrue);
      expect(draft.monthlyRentUzs, 3500000);
      expect(draft.amenities.single, 'Wi-Fi');
      expect(draft.contactPhone, '+998901234567');
    });

    test('going back and changing one step keeps the others', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(listingDraftProvider.notifier);
      notifier.updateLocation(
        address: 'St. Movarounnahr, 24',
        latitude: 41.3407,
        longitude: 69.2878,
      );
      notifier.updateRentAndAmenities(
        monthlyRentUzs: 3500000,
        amenities: ['Wi-Fi'],
        isAvailable: true,
        contactPhone: '',
      );

      notifier.updateDetails(
        title: 'Changed title',
        description: 'Changed description for the room.',
        district: 'Yunusobod',
        propertyType: 'Private Room',
        roomCount: 1,
        audience: ListingAudience.studentsWelcome,
        photos: const [],
      );

      final draft = container.read(listingDraftProvider);
      expect(draft.title, 'Changed title');
      expect(draft.latitude, 41.3407);
      expect(draft.monthlyRentUzs, 3500000);
    });

    test('clearing the coordinates keeps the address', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(listingDraftProvider.notifier);
      notifier.updateLocation(
        address: 'Amir Temur 19',
        latitude: 41.3,
        longitude: 69.2,
      );

      notifier.updateLocation(
        address: 'Amir Temur 19',
        latitude: null,
        longitude: null,
      );

      final draft = container.read(listingDraftProvider);
      expect(draft.hasValidCoordinates, isFalse);
      expect(draft.address, 'Amir Temur 19');
    });

    test('loading a listing starts an edit and clear ends it', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(listingDraftProvider.notifier);

      notifier.loadExistingListing(_listing('l1', landlordId: 'x'));
      final editing = container.read(listingDraftProvider);
      expect(editing.isEditing, isTrue);
      expect(editing.editingListingId, 'l1');
      expect(editing.title, 'Room l1');
      expect(editing.monthlyRentUzs, 3500000);

      notifier.clear();
      expect(container.read(listingDraftProvider).isEditing, isFalse);
    });
  });

  group('my listings ownership', () {
    test(
      'shows only the signed-in landlord listings, available or not',
      () async {
        final container = await _signedIn(UserRole.landlord);
        final userId = container.read(authSessionProvider)!.userId;
        final overrides = container.read(
          localLandlordOverridesProvider.notifier,
        );
        overrides.upsertListing(
          _listing(
            'mine-available',
            landlordId: userId,
            createdAt: DateTime(2026, 12, 2),
          ),
        );
        overrides.upsertListing(
          _listing(
            'mine-unavailable',
            landlordId: userId,
            available: false,
            createdAt: DateTime(2026, 12, 1),
          ),
        );
        overrides.upsertListing(
          _listing('someone-elses', landlordId: 'another-landlord'),
        );

        final listings = await container.read(
          myLandlordListingsProvider.future,
        );

        expect(listings.map((item) => item.id).toList(), [
          'mine-available',
          'mine-unavailable',
        ]);
        expect(listings.where((item) => !item.isAvailable).length, 1);
      },
    );

    test('a new landlord has no listings yet', () async {
      final container = await _signedIn(UserRole.landlord);

      final listings = await container.read(myLandlordListingsProvider.future);

      expect(listings.length, 0);
    });

    test('a student gets no landlord listings', () async {
      final container = await _signedIn(UserRole.student);
      final userId = container.read(authSessionProvider)!.userId;
      container
          .read(localLandlordOverridesProvider.notifier)
          .upsertListing(_listing('l1', landlordId: userId));

      final listings = await container.read(myLandlordListingsProvider.future);

      expect(listings.length, 0);
    });

    test('a signed-out visitor gets no listings', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final listings = await container.read(myLandlordListingsProvider.future);

      expect(listings.length, 0);
    });
  });
}
