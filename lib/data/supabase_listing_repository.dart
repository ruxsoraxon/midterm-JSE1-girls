import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../models/landlord.dart';
import '../models/listing.dart';

class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.publishableKey});

  final String url;
  final String publishableKey;

  factory SupabaseConfig.fromEnvironment() {
    const url = String.fromEnvironment('SUPABASE_URL');
    const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (url.isEmpty || publishableKey.isEmpty) {
      throw StateError(
        'Supabase mode requires SUPABASE_URL and '
        'SUPABASE_PUBLISHABLE_KEY dart-defines.',
      );
    }
    return const SupabaseConfig(url: url, publishableKey: publishableKey);
  }
}

class SupabaseRestException implements Exception {
  const SupabaseRestException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'Supabase REST request failed ($statusCode): $message';
}

class SupabaseRestClient {
  SupabaseRestClient({
    required this._config,
    http.Client? client,
    this._accessToken,
  }) : _client = client ?? http.Client();

  final SupabaseConfig _config;
  final http.Client _client;
  final String? _accessToken;

  String get _baseUrl => _config.url.endsWith('/')
      ? _config.url.substring(0, _config.url.length - 1)
      : _config.url;

  Map<String, String> get _headers => {
    'apikey': _config.publishableKey,
    'Authorization': 'Bearer ${_accessToken ?? _config.publishableKey}',
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Future<List<Map<String, dynamic>>> select(
    String relation, {
    required String columns,
    Map<String, String> filters = const {},
    String? order,
  }) async {
    final query = <String, String>{'select': columns, ...filters};
    if (order != null) query['order'] = order;
    final baseUrl = _config.url.endsWith('/')
        ? _config.url.substring(0, _config.url.length - 1)
        : _config.url;
    final uri = Uri.parse('$baseUrl/rest/v1/$relation')
        .replace(queryParameters: query);
    final response = await _client.get(
      uri,
      headers: {
        'apikey': _config.publishableKey,
        'Authorization': 'Bearer ${_accessToken ?? _config.publishableKey}',
        'Accept': 'application/json',
      },
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SupabaseRestException(response.statusCode, response.body);
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const FormatException('Supabase returned a non-list response.');
    }
    return decoded
        .map((row) {
          if (row is! Map<String, dynamic>) {
            throw const FormatException('Supabase returned an invalid row.');
          }
          return row;
        })
        .toList(growable: false);
  }

  Future<void> insert(
    String relation, {
    required Map<String, dynamic> values,
    bool ignoreDuplicates = false,
  }) async {
    final uri = Uri.parse('$_baseUrl/rest/v1/$relation');
    final response = await _client.post(
      uri,
      headers: {
        ..._headers,
        'Prefer': ignoreDuplicates
            ? 'resolution=ignore-duplicates,return=minimal'
            : 'return=minimal',
      },
      body: jsonEncode(values),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SupabaseRestException(response.statusCode, response.body);
    }
  }

  Future<void> delete(
    String relation, {
    required Map<String, String> filters,
  }) async {
    final uri = Uri.parse('$_baseUrl/rest/v1/$relation')
        .replace(queryParameters: filters);
    final response = await _client.delete(uri, headers: _headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SupabaseRestException(response.statusCode, response.body);
    }
  }

  Future<void> update(
    String relation, {
    required Map<String, String> filters,
    required Map<String, dynamic> values,
  }) async {
    final uri = Uri.parse('$_baseUrl/rest/v1/$relation')
        .replace(queryParameters: filters);
    final response = await _client.patch(
      uri,
      headers: {..._headers, 'Prefer': 'return=minimal'},
      body: jsonEncode(values),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SupabaseRestException(response.statusCode, response.body);
    }
  }

  Future<dynamic> rpc(
    String functionName, {
    Map<String, dynamic> params = const {},
  }) async {
    final uri = Uri.parse('$_baseUrl/rest/v1/rpc/$functionName');
    final response = await _client.post(
      uri,
      headers: _headers,
      body: jsonEncode(params),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SupabaseRestException(response.statusCode, response.body);
    }
    if (response.body.isEmpty) return null;
    return jsonDecode(response.body);
  }

  void close() => _client.close();
}

class UniversityCampus {
  const UniversityCampus({
    required this.id,
    required this.universityId,
    required this.universityName,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String universityId;
  final String universityName;
  final String name;
  final String address;
  final double latitude;
  final double longitude;

  factory UniversityCampus.fromMap(Map<String, dynamic> map) {
    final university = map['universities'];
    if (university is! Map<String, dynamic>) {
      throw const FormatException('Campus university relation is missing.');
    }
    return UniversityCampus(
      id: map['id'] as String,
      universityId: map['university_id'] as String,
      universityName: university['name'] as String,
      name: map['name'] as String,
      address: map['address'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
    );
  }
}

class SupabaseListingRepository {
  const SupabaseListingRepository(this._client);

  final SupabaseRestClient _client;

  Future<Landlord?> getLandlordProfile(String id) async {
    final rows = await _client.select(
      'public_landlord_profiles',
      columns: 'id,display_name,avatar_path,is_verified,created_at',
      filters: {'id': 'eq.$id'},
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return Landlord(
      id: row['id'] as String,
      name: row['display_name'] as String? ?? 'Landlord',
      phone: '',
      isVerified: row['is_verified'] as bool? ?? false,
      trustSummary: '',
      joinedAt: DateTime.parse(row['created_at'] as String),
      avatarUrl: row['avatar_path'] as String?,
    );
  }

  Future<List<Listing>> getListings() async {
    final rows = await _client.select(
      'public_listings',
      columns:
          'id,landlord_id,title,description,district,address,'
          'monthly_rent_uzs,room_count,property_type,amenities,'
          'is_available,latitude,longitude,audience,created_at',
      order: 'created_at.desc',
    );
    return rows.map(Listing.fromMap).toList(growable: false);
  }

  Future<Listing?> getListingById(String id) async {
    final rows = await _client.select(
      'public_listings',
      columns:
          'id,landlord_id,title,description,district,address,'
          'monthly_rent_uzs,room_count,property_type,amenities,'
          'is_available,latitude,longitude,audience,created_at',
      filters: {'id': 'eq.$id'},
    );
    return rows.isEmpty ? null : Listing.fromMap(rows.single);
  }

  Future<List<UniversityCampus>> getActiveCampuses() async {
    final rows = await _client.select(
      'university_campuses',
      columns:
          'id,university_id,name,address,latitude,longitude,'
          'universities(name)',
      filters: {'is_active': 'eq.true'},
      order: 'name.asc',
    );
    return rows.map(UniversityCampus.fromMap).toList(growable: false);
  }
}

final supabaseConfigProvider = Provider<SupabaseConfig?>((ref) => null);

final supabaseRestClientProvider = Provider<SupabaseRestClient?>((ref) {
  final config = ref.watch(supabaseConfigProvider);
  if (config == null) return null;
  final client = SupabaseRestClient(config: config);
  ref.onDispose(client.close);
  return client;
});

final supabaseListingRepositoryProvider = Provider<SupabaseListingRepository?>((
  ref,
) {
  final client = ref.watch(supabaseRestClientProvider);
  return client == null ? null : SupabaseListingRepository(client);
});

final activeCampusesProvider = FutureProvider<List<UniversityCampus>>((ref) {
  final repository = ref.watch(supabaseListingRepositoryProvider);
  if (repository == null) {
    throw StateError('The campus catalog requires Supabase data mode.');
  }
  return repository.getActiveCampuses();
});
