import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../data/listing_repository.dart';
import '../data/supabase_listing_repository.dart';
import '../models/listing.dart';
import 'landlord_listing_validators.dart';
import 'listing_draft.dart';
import 'uz_phone.dart';

class LandlordListingsException implements Exception {
  const LandlordListingsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LocalLandlordOverrides {
  const LocalLandlordOverrides({
    this.listingsById = const {},
    this.phoneByUserId = const {},
  });

  final Map<String, Listing> listingsById;
  final Map<String, String> phoneByUserId;

  LocalLandlordOverrides copyWith({
    Map<String, Listing>? listingsById,
    Map<String, String>? phoneByUserId,
  }) {
    return LocalLandlordOverrides(
      listingsById: listingsById ?? this.listingsById,
      phoneByUserId: phoneByUserId ?? this.phoneByUserId,
    );
  }
}

class LocalLandlordOverridesNotifier extends Notifier<LocalLandlordOverrides> {
  @override
  LocalLandlordOverrides build() => const LocalLandlordOverrides();

  void upsertListing(Listing listing) {
    state = state.copyWith(
      listingsById: {...state.listingsById, listing.id: listing},
    );
  }

  void savePhone(String userId, String phone) {
    state = state.copyWith(
      phoneByUserId: {...state.phoneByUserId, userId: phone.trim()},
    );
  }
}

final localLandlordOverridesProvider =
    NotifierProvider<LocalLandlordOverridesNotifier, LocalLandlordOverrides>(
      LocalLandlordOverridesNotifier.new,
    );

class LandlordListingsService {
  LandlordListingsService({required this.ref, this.config, http.Client? client})
    : _client = client ?? http.Client();

  final Ref ref;
  final SupabaseConfig? config;
  final http.Client _client;

  static const _listingColumns =
      'id,landlord_id,title,description,district,address,'
      'monthly_rent_uzs,room_count,property_type,amenities,'
      'is_available,latitude,longitude,audience,created_at,photo_urls';

  String get _baseUrl {
    final raw = config!.url;
    return raw.endsWith('/') ? raw.substring(0, raw.length - 1) : raw;
  }

  Map<String, String> _headers(String accessToken) => {
    'apikey': config!.publishableKey,
    'Authorization': 'Bearer $accessToken',
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  LandlordListingsException _failure(http.Response response, String action) {
    if (response.statusCode == 401) {
      return const LandlordListingsException(
        'Your session expired. Please sign in again.',
      );
    }
    return LandlordListingsException(
      'Could not $action (${response.statusCode}).',
    );
  }

  Future<List<Listing>> fetchMyListings(AuthSession session) async {
    if (config == null) {
      final base = ref.read(listingRepositoryProvider).getAllListings();
      final overrides = ref.read(localLandlordOverridesProvider).listingsById;
      final merged = <String, Listing>{
        for (final item in base) item.id: item,
        ...overrides,
      };
      final owned =
          merged.values
              .where((listing) => listing.landlordId == session.userId)
              .toList(growable: false)
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return owned;
    }

    final uri = Uri.parse('$_baseUrl/rest/v1/listings').replace(
      queryParameters: {
        'select': _listingColumns,
        'landlord_id': 'eq.${session.userId}',
        'order': 'created_at.desc',
      },
    );
    final response = await _client.get(
      uri,
      headers: _headers(session.accessToken),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _failure(response, 'load your listings');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const LandlordListingsException('Invalid response from server.');
    }
    final listings = <Listing>[];
    for (final row in decoded) {
      if (row is Map) {
        final listing = Listing.fromMap(row.cast<String, dynamic>());
        if (listing.landlordId == session.userId) {
          listings.add(listing);
        }
      }
    }
    return listings;
  }

  Future<String> fetchLandlordPhone(AuthSession session) async {
    if (config == null) {
      final local = ref
          .read(localLandlordOverridesProvider)
          .phoneByUserId[session.userId];
      if (local != null && local.isNotEmpty) return local;
      return ref
              .read(listingRepositoryProvider)
              .getLandlordById(session.userId)
              ?.phone ??
          '';
    }

    final uri = Uri.parse('$_baseUrl/rest/v1/profiles').replace(
      queryParameters: {'select': 'phone', 'id': 'eq.${session.userId}'},
    );
    final response = await _client.get(
      uri,
      headers: _headers(session.accessToken),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      return '';
    }
    final decoded = jsonDecode(response.body);
    if (decoded is List && decoded.isNotEmpty) {
      final first = decoded.first;
      if (first is Map) {
        return (first['phone'] as String?)?.trim() ?? '';
      }
    }
    return '';
  }

  Future<Listing> saveListing({
    required AuthSession session,
    required ListingDraft draft,
    required bool publish,
  }) async {
    if (session.role != UserRole.landlord) {
      throw const LandlordListingsException(
        'Only the listing owner can publish this listing.',
      );
    }
    final phone = UzbekPhone.normalize(draft.contactPhone);
    if (publish) {
      if (phone == null) {
        throw LandlordListingsException(
          LandlordListingValidators.validatePublishPhone(draft.contactPhone) ??
              'A valid phone number is required.',
        );
      }
      final coordError = LandlordListingValidators.validateCoordinates(
        latitude: draft.latitude,
        longitude: draft.longitude,
      );
      if (coordError != null) {
        throw LandlordListingsException(coordError);
      }
    }

    final rent = draft.monthlyRentUzs;
    if (rent == null || rent <= 0) {
      throw const LandlordListingsException('Monthly rent is required.');
    }

    if (config == null) {
      if (draft.editingListingId != null) {
        final existing =
            ref
                .read(localLandlordOverridesProvider)
                .listingsById[draft.editingListingId] ??
            ref
                .read(listingRepositoryProvider)
                .getListingById(draft.editingListingId!);
        if (existing != null && existing.landlordId != session.userId) {
          throw const LandlordListingsException(
            'Only the listing owner can publish this listing.',
          );
        }
      }
      if (phone != null) {
        ref
            .read(localLandlordOverridesProvider.notifier)
            .savePhone(session.userId, phone);
      }
      final saved = Listing(
        id:
            draft.editingListingId ??
            'listing_${DateTime.now().microsecondsSinceEpoch}',
        landlordId: session.userId,
        title: draft.title.trim(),
        description: draft.description.trim(),
        district: draft.district.trim(),
        address: draft.address.trim(),
        monthlyRentUzs: rent,
        roomCount: draft.roomCount,
        propertyType: draft.propertyType,
        amenities: List<String>.unmodifiable(draft.amenities),
        photoUrls: List<String>.unmodifiable(draft.uploadedPhotoUrls),
        isAvailable: draft.isAvailable,
        createdAt: DateTime.now(),
        latitude: draft.latitude,
        longitude: draft.longitude,
        forWhom: draft.audience,
      );
      ref.read(localLandlordOverridesProvider.notifier).upsertListing(saved);
      return saved;
    }

    if (phone != null) {
      final profileUri = Uri.parse('$_baseUrl/rest/v1/profiles')
          .replace(queryParameters: {'id': 'eq.${session.userId}'});
      final profileResponse = await _client.patch(
        profileUri,
        headers: _headers(session.accessToken),
        body: jsonEncode({'phone': phone}),
      );
      if (profileResponse.statusCode < 200 ||
          profileResponse.statusCode >= 300) {
        throw _failure(profileResponse, 'save your contact phone');
      }
    }

    final payload = <String, dynamic>{
      'landlord_id': session.userId,
      'title': draft.title.trim(),
      'description': draft.description.trim(),
      'district': draft.district.trim(),
      'address': draft.address.trim(),
      'monthly_rent_uzs': rent,
      'room_count': draft.roomCount,
      'property_type': draft.propertyType,
      'amenities': draft.amenities,
      'is_available': draft.isAvailable,
      'is_published': publish,
      'latitude': draft.latitude,
      'longitude': draft.longitude,
      'audience': _audienceToDb(draft.audience),
      'photo_urls': draft.uploadedPhotoUrls,
    };

    final headers = {
      ..._headers(session.accessToken),
      'Prefer': 'return=representation',
    };

    final http.Response response;
    if (draft.editingListingId == null) {
      final uri = Uri.parse('$_baseUrl/rest/v1/listings');
      response = await _client.post(
        uri,
        headers: headers,
        body: jsonEncode(payload),
      );
    } else {
      final uri = Uri.parse('$_baseUrl/rest/v1/listings').replace(
        queryParameters: {
          'id': 'eq.${draft.editingListingId}',
          'landlord_id': 'eq.${session.userId}',
        },
      );
      response = await _client.patch(
        uri,
        headers: headers,
        body: jsonEncode(payload),
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _failure(response, 'save the listing');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! List || decoded.isEmpty || decoded.first is! Map) {
      throw const LandlordListingsException('Server returned no listing row.');
    }
    final firstMap = (decoded.first as Map).cast<String, dynamic>();
    return Listing.fromMap(firstMap);
  }

  static String _audienceToDb(ListingAudience audience) => switch (audience) {
    ListingAudience.studentsWelcome => 'students_welcome',
    ListingAudience.girls => 'girls',
    ListingAudience.boys => 'boys',
  };
}

final landlordListingsServiceProvider = Provider<LandlordListingsService>((
  ref,
) {
  final config = ref.watch(supabaseConfigProvider);
  return LandlordListingsService(ref: ref, config: config);
});

final myLandlordListingsProvider = FutureProvider<List<Listing>>((ref) async {
  final session = ref.watch(authSessionProvider);
  if (session == null || session.role != UserRole.landlord) {
    return const [];
  }
  return ref.watch(landlordListingsServiceProvider).fetchMyListings(session);
});

final landlordContactPhoneProvider = FutureProvider<String>((ref) async {
  final session = ref.watch(authSessionProvider);
  if (session == null || session.role != UserRole.landlord) {
    return '';
  }
  return ref.watch(landlordListingsServiceProvider).fetchLandlordPhone(session);
});
