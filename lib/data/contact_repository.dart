import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../models/landlord.dart';
import '../models/listing.dart';
import '../viewing_requests/viewing_request.dart';
import 'listing_repository.dart';
import 'supabase_listing_repository.dart';
import '../auth/auth_validators.dart';

class LandlordContactInfo {
  const LandlordContactInfo({
    required this.landlordId,
    required this.landlordName,
    required this.phone,
    this.isPhoneVerified = false,
  });

  final String landlordId;
  final String landlordName;
  final String phone;

  /// Landlord phones are stored as unverified contact info.
  final bool isPhoneVerified;
}

class ContactAccessException implements Exception {
  const ContactAccessException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ContactRepository {
  ContactRepository({
    this.config,
    http.Client Function()? httpClientFactory,
    ListingRepository? sampleRepository,
  }) : _httpClientFactory = httpClientFactory ?? http.Client.new,
       _sampleRepository = sampleRepository ?? ListingRepository();

  final SupabaseConfig? config;
  final http.Client Function() _httpClientFactory;
  final ListingRepository _sampleRepository;

  /// In-memory student phone store for sample mode / tests without Supabase.
  static final Map<String, String> _localProfilePhones = {};
  static final Map<String, List<ViewingRequest>> _localViewingRequests = {};

  SupabaseRestClient _clientFor(String? accessToken) {
    return SupabaseRestClient(
      config: config!,
      client: _httpClientFactory(),
      accessToken: accessToken,
    );
  }

  /// Reads the landlord's phone number ONLY when the caller is authenticated
  /// AND the listing is published.
  Future<LandlordContactInfo> getLandlordContact({
    required Listing listing,
    required AuthSession? session,
    bool isPublished = true,
  }) async {
    if (session == null || session.accessToken.isEmpty) {
      throw const ContactAccessException(
        'Sign in with your student account to view landlord contact details.',
      );
    }
    if (!isPublished || !listing.isAvailable) {
      throw const ContactAccessException(
        'Contact details are only available for published, active listings.',
      );
    }

    if (config == null) {
      final Landlord? landlord = _sampleRepository.getLandlordById(
        listing.landlordId,
      );
      final phone = landlord?.phone.trim() ?? '';
      if (landlord == null || phone.isEmpty) {
        throw const ContactAccessException(
          'This landlord has not provided a contact phone number.',
        );
      }
      return LandlordContactInfo(
        landlordId: landlord.id,
        landlordName: landlord.name,
        phone: phone,
        isPhoneVerified: false,
      );
    }

    final client = _clientFor(session.accessToken);
    try {
      final rawPhone = await client.rpc(
        'get_listing_contact_phone',
        params: {'listing_uuid': listing.id},
      );
      final phone = rawPhone is String ? rawPhone.trim() : '';
      if (phone.isEmpty) {
        throw const ContactAccessException(
          'Landlord contact phone is unavailable for this listing.',
        );
      }

      final landlordRows = await client.select(
        'public_landlord_profiles',
        columns: 'id,display_name',
        filters: {'id': 'eq.${listing.landlordId}'},
      );
      final landlordName = landlordRows.isNotEmpty
          ? (landlordRows.first['display_name'] as String? ?? 'Landlord')
          : 'Landlord';

      return LandlordContactInfo(
        landlordId: listing.landlordId,
        landlordName: landlordName,
        phone: phone,
        isPhoneVerified: false,
      );
    } finally {
      client.close();
    }
  }

  /// Reads the signed-in student's saved profile phone number (`profiles.phone`).
  Future<String?> getStudentProfilePhone({
    required AuthSession? session,
  }) async {
    if (session == null) return null;
    if (config == null) {
      return _localProfilePhones[session.userId];
    }
    final client = _clientFor(session.accessToken);
    try {
      final rows = await client.select(
        'profiles',
        columns: 'phone',
        filters: {'id': 'eq.${session.userId}'},
      );
      if (rows.isEmpty) return null;
      final phone = rows.first['phone'] as String?;
      return (phone == null || phone.trim().isEmpty) ? null : phone.trim();
    } finally {
      client.close();
    }
  }

  /// Saves/updates the student's phone number on `public.profiles`. Only
  /// Uzbekistan numbers are accepted, and they are stored as +998 plus nine
  /// digits.
  Future<void> saveStudentProfilePhone({
    required AuthSession session,
    required String phone,
  }) async {
    final normalized = AuthValidators.normalizePhone(phone);
    if (normalized == null) {
      throw const ContactAccessException(
        'Enter an Uzbekistan phone number, e.g. +998 90 123 45 67.',
      );
    }
    if (config == null) {
      _localProfilePhones[session.userId] = normalized;
      return;
    }
    final client = _clientFor(session.accessToken);
    try {
      await client.update(
        'profiles',
        filters: {'id': 'eq.${session.userId}'},
        values: {'phone': normalized},
      );
    } finally {
      client.close();
    }
  }

  /// Submits a viewing request to `public.viewing_requests` WITHOUT storing a
  /// duplicate phone column—reusing `profiles.phone`.
  Future<void> submitViewingRequest({
    required AuthSession session,
    required String listingId,
    required String landlordId,
    required String studentName,
    required String preferredTime,
  }) async {
    final profilePhone = await getStudentProfilePhone(session: session);
    if (profilePhone == null || profilePhone.trim().isEmpty) {
      throw const ContactAccessException(
        'Add a valid phone number to your profile before submitting a viewing request.',
      );
    }
    if (config == null) {
      final requests = _localViewingRequests.putIfAbsent(
        session.userId,
        () => [],
      );
      final createdAt = DateTime.now();
      requests.insert(
        0,
        ViewingRequest(
          id: 'request-${createdAt.microsecondsSinceEpoch}',
          listingId: listingId,
          landlordId: landlordId,
          studentName: studentName.trim(),
          phone: profilePhone.trim(),
          preferredTime: preferredTime.trim(),
          createdAt: createdAt,
        ),
      );
      return;
    }

    final client = _clientFor(session.accessToken);
    try {
      await client.insert(
        'viewing_requests',
        values: {
          'listing_id': listingId,
          'student_id': session.userId,
          'student_name': studentName.trim(),
          'preferred_time': preferredTime.trim(),
        },
      );
    } finally {
      client.close();
    }
  }

  /// Loads this student's persisted viewing requests, newest first.
  Future<List<ViewingRequest>> getViewingRequests({
    required AuthSession session,
  }) async {
    if (config == null) {
      return List.unmodifiable(
        _localViewingRequests[session.userId] ?? const [],
      );
    }

    final client = _clientFor(session.accessToken);
    try {
      final rows = await client.select(
        'viewing_requests',
        columns:
            'id,listing_id,student_name,preferred_time,created_at,'
            'profiles!viewing_requests_student_id_fkey(phone),'
            'listings!viewing_requests_listing_id_fkey(landlord_id)',
        filters: {'student_id': 'eq.${session.userId}'},
        order: 'created_at.desc',
      );
      return rows
          .map((row) {
            final profile = row['profiles'];
            final listing = row['listings'];
            return ViewingRequest(
              id: row['id'] as String,
              listingId: row['listing_id'] as String,
              landlordId: listing is Map<String, dynamic>
                  ? listing['landlord_id'] as String? ?? ''
                  : '',
              studentName: row['student_name'] as String,
              phone: profile is Map<String, dynamic>
                  ? profile['phone'] as String? ?? ''
                  : '',
              preferredTime: row['preferred_time'] as String,
              createdAt: DateTime.parse(row['created_at'] as String),
            );
          })
          .toList(growable: false);
    } finally {
      client.close();
    }
  }
}

final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  return ContactRepository(
    config: ref.watch(supabaseConfigProvider),
    sampleRepository: ref.watch(listingRepositoryProvider),
  );
});

final studentProfilePhoneProvider = FutureProvider<String?>((ref) async {
  final session = ref.watch(authSessionProvider);
  if (session == null) return null;
  return ref
      .watch(contactRepositoryProvider)
      .getStudentProfilePhone(session: session);
});
