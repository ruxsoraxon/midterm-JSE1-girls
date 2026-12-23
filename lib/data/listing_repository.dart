import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../landlord_dashboard/landlord_listings_repository.dart';
import '../models/landlord.dart';
import '../models/listing.dart';
import 'listing_sort.dart';
import 'supabase_listing_repository.dart';

class ListingRepository {
  final List<Landlord> _landlords;
  final List<Listing> _listings;
  final List<UniversityCampus> _campuses;

  ListingRepository({
    List<Landlord>? landlords,
    List<Listing>? listings,
    List<UniversityCampus>? campuses,
  }) : _landlords = List.unmodifiable(landlords ?? sampleLandlords),
       _listings = List.unmodifiable(listings ?? sampleListings),
       _campuses = List.unmodifiable(campuses ?? sampleCampuses);

  List<Listing> getAllListings() => _listings;

  /// Supported campuses used as the reference point for distances. A listing
  /// is not tied to one campus: distances are computed per selected campus.
  List<UniversityCampus> getActiveCampuses() => _campuses;

  List<Landlord> getAllLandlords() => _landlords;

  Listing? getListingById(String id) {
    for (final listing in _listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  Landlord? getLandlordById(String id) {
    for (final landlord in _landlords) {
      if (landlord.id == id) return landlord;
    }
    return null;
  }

  List<Listing> getListingsByLandlord(String landlordId) {
    return _listings
        .where((listing) => listing.landlordId == landlordId)
        .toList(growable: false);
  }

  List<Listing> searchListings({
    String? query,
    String? district,
    int? maxMonthlyRentUzs,
    bool onlyAvailable = false,
    ListingAudience? forWhom,
  }) {
    final normalizedQuery = query?.trim().toLowerCase() ?? '';
    final normalizedDistrict = district?.trim().toLowerCase() ?? '';

    return _listings
        .where((listing) {
          if (onlyAvailable && !listing.isAvailable) {
            return false;
          }
          if (normalizedDistrict.isNotEmpty &&
              normalizedDistrict != 'all' &&
              listing.district.toLowerCase() != normalizedDistrict) {
            return false;
          }
          if (maxMonthlyRentUzs != null &&
              listing.monthlyRentUzs > maxMonthlyRentUzs) {
            return false;
          }
          if (forWhom != null && listing.forWhom != forWhom) {
            return false;
          }
          if (normalizedQuery.isNotEmpty) {
            final matchesTitle = listing.title.toLowerCase().contains(
              normalizedQuery,
            );
            final matchesDescription = listing.description
                .toLowerCase()
                .contains(normalizedQuery);
            final matchesDistrict = listing.district.toLowerCase().contains(
              normalizedQuery,
            );
            final matchesAddress = listing.address.toLowerCase().contains(
              normalizedQuery,
            );
            final matchesAmenities = listing.amenities.any(
              (amenity) => amenity.toLowerCase().contains(normalizedQuery),
            );
            if (!matchesTitle &&
                !matchesDescription &&
                !matchesDistrict &&
                !matchesAddress &&
                !matchesAmenities) {
              return false;
            }
          }
          return true;
        })
        .toList(growable: false);
  }

  LandlordTrustBadge getBadgeForLandlord(String landlordId) {
    final activeCount = _listings
        .where(
          (listing) => listing.landlordId == landlordId && listing.isAvailable,
        )
        .length;
    return LandlordTrustBadge.fromPostingCount(activeCount);
  }

  /// Same supported-campus catalog as the Supabase catalog migration.
  static const List<UniversityCampus> sampleCampuses = [
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000001',
      universityId: '10000000-0000-0000-0000-000000000001',
      universityName: 'Westminster International University in Tashkent',
      name: 'Main campus',
      address: '12 Istiqbol Street, Tashkent',
      latitude: 41.3066075,
      longitude: 69.2818177,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000002',
      universityId: '10000000-0000-0000-0000-000000000002',
      universityName: 'Tashkent University of Information Technologies named after Muhammad al-Khwarizmi',
      name: 'Main campus',
      address: '108 Amir Temur Avenue, Tashkent',
      latitude: 41.3407064,
      longitude: 69.2878405,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000003',
      universityId: '10000000-0000-0000-0000-000000000003',
      universityName: 'New Uzbekistan University',
      name: 'Main campus',
      address: '1 Movarounnahr Street, Mirzo Ulugbek District, Tashkent',
      latitude: 41.3160585,
      longitude: 69.2956394,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000004',
      universityId: '10000000-0000-0000-0000-000000000004',
      universityName: 'Inha University in Tashkent',
      name: 'Main campus',
      address: '9 Ziyolilar Street, Mirzo Ulugbek District, Tashkent',
      latitude: 41.3382118,
      longitude: 69.3346392,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000005',
      universityId: '10000000-0000-0000-0000-000000000005',
      universityName: 'Turin Polytechnic University in Tashkent',
      name: 'Main campus',
      address: '17 Kichik Halqa Yoli, Olmazor District, Tashkent',
      latitude: 41.3520249,
      longitude: 69.2220966,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000006',
      universityId: '10000000-0000-0000-0000-000000000006',
      universityName: 'National University of Uzbekistan',
      name: 'Main campus',
      address: '4 Universitet Street, Olmazor District, Tashkent',
      latitude: 41.3504825,
      longitude: 69.2042716,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000007',
      universityId: '10000000-0000-0000-0000-000000000007',
      universityName: 'Tashkent State University of Economics',
      name: 'Main campus',
      address: '49 Islom Karimov Street, Tashkent',
      latitude: 41.3089159,
      longitude: 69.2491520,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000008',
      universityId: '10000000-0000-0000-0000-000000000008',
      universityName: 'Tashkent State University of Law',
      name: 'Main campus',
      address: '35 Sayilgoh Street, Tashkent',
      latitude: 41.3109060,
      longitude: 69.2775184,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000009',
      universityId: '10000000-0000-0000-0000-000000000009',
      universityName: 'University of World Economy and Diplomacy',
      name: 'Main campus',
      address: '54 Mustaqillik Avenue, Tashkent',
      latitude: 41.3240576,
      longitude: 69.3209825,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000010',
      universityId: '10000000-0000-0000-0000-000000000010',
      universityName: 'Central Asian University in Tashkent',
      name: 'Main campus',
      address: '264 Milliy Bog Street, Yashnobod District, Tashkent',
      latitude: 41.3276401,
      longitude: 69.4278325,
    ),
    UniversityCampus(
      id: '20000000-0000-0000-0000-000000000011',
      universityId: '10000000-0000-0000-0000-000000000011',
      universityName: 'Islom Karimov Tashkent State Technical University',
      name: 'Main campus',
      address: '2 Universitet Street, Olmazor District, Tashkent',
      latitude: 41.3532453,
      longitude: 69.2051584,
    ),
  ];

  static final List<Landlord> sampleLandlords = [
    Landlord(
      id: 'landlord_1',
      name: 'Azizbek Karimov',
      phone: '+998 90 123 45 67',
      isVerified: true,
      trustSummary: 'Verified owner · Transparent student lease terms',
      rating: 4.9,
      reviewCount: 14,
      joinedAt: DateTime(2024, 9, 1),
    ),
    Landlord(
      id: 'landlord_2',
      name: 'Dilnoza Rustamova',
      phone: '+998 93 456 78 90',
      isVerified: true,
      trustSummary: 'Verified owner · Quiet study-friendly apartments',
      rating: 4.7,
      reviewCount: 9,
      joinedAt: DateTime(2025, 1, 15),
    ),
    Landlord(
      id: 'landlord_3',
      name: 'Javohir Tursunov',
      phone: '+998 97 789 01 23',
      isVerified: false,
      trustSummary: 'Newer host · Awaiting full document verification',
      rating: 4.3,
      reviewCount: 3,
      joinedAt: DateTime(2026, 8, 10),
    ),
  ];

  static final List<Listing> sampleListings = [
    Listing(
      id: 'listing_1',
      landlordId: 'landlord_1',
      title: 'Bright 2-Room Apartment Near Campus Route',
      description: 'Clean 2-room apartment with study desks, high-speed internet, and easy public transit access for students.',
      district: 'Mirzo-Ulugbek',
      address: 'Buyuk Ipak Yuli street, block 42',
      monthlyRentUzs: 4560000,
      roomCount: 2,
      propertyType: 'Apartment',
      amenities: ['Wi-Fi', 'Washing Machine', 'Air Conditioning', 'Study Desk'],
      photoUrls: ['assets/app_icon.png'],
      isAvailable: true,
      createdAt: DateTime(2026, 10, 5),
      latitude: 41.3412,
      longitude: 69.3361,
      forWhom: ListingAudience.studentsWelcome,
    ),
    Listing(
      id: 'listing_2',
      landlordId: 'landlord_1',
      title: 'Private Room in Shared Student Flat',
      description: 'Furnished private room with shared kitchen and bathroom. Quiet building suitable for exam prep.',
      district: 'New Tashkent',
      address: 'Mahtumquli corridor area, building 12',
      monthlyRentUzs: 2500000,
      roomCount: 1,
      propertyType: 'Private Room',
      amenities: ['Wi-Fi', 'Washing Machine', 'Heating'],
      photoUrls: ['assets/app_icon.png'],
      isAvailable: true,
      createdAt: DateTime(2026, 10, 12),
      latitude: 41.3450,
      longitude: 69.3420,
      forWhom: ListingAudience.girls,
    ),
    Listing(
      id: 'listing_3',
      landlordId: 'landlord_2',
      title: 'Cozy 1-Room Flat Near Metro & Shops',
      description: 'Compact 1-room apartment close to grocery stores, cafes, and metro line with clear utility rules.',
      district: 'Chilonzor',
      address: 'Bunyodkor avenue, 8th kvartal',
      monthlyRentUzs: 3800000,
      roomCount: 1,
      propertyType: 'Apartment',
      amenities: [
        'Wi-Fi',
        'Refrigerator',
        'Washing Machine',
        'Air Conditioning',
      ],
      photoUrls: ['assets/app_icon.png'],
      isAvailable: true,
      createdAt: DateTime(2026, 10, 18),
      latitude: 41.2856,
      longitude: 69.2034,
      forWhom: ListingAudience.boys,
    ),
    Listing(
      id: 'listing_4',
      landlordId: 'landlord_3',
      title: 'Shared 3-Room Apartment for Roommates',
      description: 'Spacious 3-room flat well-suited for three students sharing rent and bills.',
      district: 'Yunusobod',
      address: 'Amir Temur street, block 19',
      monthlyRentUzs: 4780000,
      roomCount: 3,
      propertyType: 'Shared Room',
      amenities: ['Wi-Fi', 'Washing Machine', 'Balcony'],
      photoUrls: ['assets/app_icon.png'],
      isAvailable: false,
      createdAt: DateTime(2026, 10, 24),
      latitude: 41.3385,
      longitude: 69.2845,
      forWhom: ListingAudience.studentsWelcome,
    ),
  ];
}

final listingRepositoryProvider = Provider<ListingRepository>((ref) {
  return ListingRepository();
});

final listingsProvider = Provider<List<Listing>>((ref) {
  return ref.watch(listingRepositoryProvider).getAllListings();
});

final loadListingsProvider = FutureProvider<List<Listing>>((ref) async {
  final remote = ref.watch(supabaseListingRepositoryProvider);
  if (remote != null) return remote.getListings();
  return ref.watch(listingRepositoryProvider).getAllListings();
});

final loadListingByIdProvider = FutureProvider.family<Listing?, String>((
  ref,
  id,
) async {
  final remote = ref.watch(supabaseListingRepositoryProvider);
  if (remote != null) return remote.getListingById(id);
  final override = ref.watch(localLandlordOverridesProvider).listingsById[id];
  if (override != null) return override;
  return ref.watch(listingRepositoryProvider).getListingById(id);
});

/// Campuses for the distance reference, in alphabetical order. Supabase mode
/// reads the active campus table; sample mode uses
/// [ListingRepository.sampleCampuses].
final loadCampusesProvider = FutureProvider<List<UniversityCampus>>((
  ref,
) async {
  final remote = ref.watch(supabaseListingRepositoryProvider);
  final campuses = remote != null
      ? await remote.getActiveCampuses()
      : ref.watch(listingRepositoryProvider).getActiveCampuses();
  return sortCampusesByName(campuses);
});

final landlordsProvider = Provider<List<Landlord>>((ref) {
  return ref.watch(listingRepositoryProvider).getAllLandlords();
});
