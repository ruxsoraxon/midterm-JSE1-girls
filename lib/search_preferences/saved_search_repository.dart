import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/supabase_listing_repository.dart' show SupabaseConfig;
import 'saved_search.dart';

enum SavedSearchFailure { signInRequired, studentsOnly, network, other }

class SavedSearchException implements Exception {
  const SavedSearchException(this.failure);

  final SavedSearchFailure failure;

  String get message => switch (failure) {
    SavedSearchFailure.signInRequired => 'Please sign in again.',
    SavedSearchFailure.studentsOnly =>
      'Only student accounts can save searches.',
    SavedSearchFailure.network =>
      'Could not reach the server. Check your connection and try again.',
    SavedSearchFailure.other => 'Something went wrong. Please try again.',
  };

  @override
  String toString() => 'SavedSearchException($failure)';
}

/// The saved searches of one signed-in account.
abstract class SavedSearchRepository {
  Future<List<SavedSearch>> list();
  Future<SavedSearch> create(SavedSearchInput input);
  Future<SavedSearch> update(String id, SavedSearchInput input);
  Future<void> delete(String id);
}

/// Where the local copy is written. The real one uses shared_preferences, so
/// saved searches survive an app restart; tests use the in-memory one.
abstract class SavedSearchStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class InMemorySavedSearchStore implements SavedSearchStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

class SharedPreferencesSavedSearchStore implements SavedSearchStore {
  SharedPreferencesSavedSearchStore(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<String?> read(String key) async => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _preferences.setString(key, value);
  }
}

/// Sample mode: saved searches live in the local store, one list per account,
/// so one account never sees another account's searches on the same device.
class LocalSavedSearchRepository implements SavedSearchRepository {
  LocalSavedSearchRepository(this._store, this._userId);

  final SavedSearchStore _store;
  final String _userId;

  static int _counter = 0;

  String get _key => 'saved_searches.$_userId';

  Future<List<SavedSearch>> _read() async {
    final raw = await _store.read(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return [for (final row in decoded) ?_parse(row)];
    } on FormatException {
      return [];
    }
  }

  /// One stored row, or null if it is damaged. One bad row must not hide the
  /// other saved searches.
  static SavedSearch? _parse(Object? row) {
    if (row is! Map<String, dynamic>) return null;
    try {
      return SavedSearch.fromMap(row);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> _write(List<SavedSearch> searches) => _store.write(
    _key,
    jsonEncode([for (final search in searches) search.toMap()]),
  );

  @override
  Future<List<SavedSearch>> list() => _read();

  @override
  Future<SavedSearch> create(SavedSearchInput input) async {
    final now = DateTime.now().toUtc();
    final created = SavedSearch.fromInput(
      'local_${now.microsecondsSinceEpoch}_${_counter++}',
      input,
      createdAt: now,
    );
    await _write([created, ...await _read()]);
    return created;
  }

  @override
  Future<SavedSearch> update(String id, SavedSearchInput input) async {
    final searches = await _read();
    final index = searches.indexWhere((search) => search.id == id);
    if (index == -1) throw const SavedSearchException(SavedSearchFailure.other);
    final updated = SavedSearch.fromInput(
      id,
      input,
      createdAt: searches[index].createdAt,
    );
    searches[index] = updated;
    await _write(searches);
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    final searches = await _read();
    await _write([
      for (final search in searches)
        if (search.id != id) search,
    ]);
  }
}

/// A Supabase REST request that did not succeed.
class _RequestFailed implements Exception {
  const _RequestFailed(this.statusCode);

  final int statusCode;
}

/// Supabase mode: the `saved_searches` table. Row-level security limits every
/// request to the own rows of a signed-in student, using the account's access
/// token. It makes its own small requests, so it does not depend on the shared
/// Supabase client.
class SupabaseSavedSearchRepository implements SavedSearchRepository {
  SupabaseSavedSearchRepository({
    required this._config,
    required this._accessToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final SupabaseConfig _config;
  final String _accessToken;
  final http.Client _client;

  static const _columns =
      'id,name,query_text,max_monthly_rent_uzs,audience,campus_id,created_at';

  void close() => _client.close();

  Uri _uri(Map<String, String> query) {
    final url = _config.url.endsWith('/')
        ? _config.url.substring(0, _config.url.length - 1)
        : _config.url;
    return Uri.parse('$url/rest/v1/saved_searches')
        .replace(queryParameters: query);
  }

  /// Sends one request and returns the rows when [returnRows] is true.
  Future<List<Map<String, dynamic>>> _send(
    String method,
    Map<String, String> query, {
    Map<String, dynamic>? body,
    bool returnRows = true,
  }) async {
    final request = http.Request(method, _uri(query))
      ..headers.addAll({
        'apikey': _config.publishableKey,
        'Authorization': 'Bearer $_accessToken',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (method != 'GET')
          'Prefer': returnRows ? 'return=representation' : 'return=minimal',
      });
    if (body != null) request.body = jsonEncode(body);
    try {
      final response = await http.Response.fromStream(
        await _client.send(request),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _RequestFailed(response.statusCode);
      }
      if (!returnRows || response.body.isEmpty) return const [];
      final decoded = jsonDecode(response.body);
      if (decoded is! List) throw const FormatException('Not a list.');
      return [
        for (final row in decoded)
          if (row is Map<String, dynamic>)
            row
          else
            throw const FormatException('Not a row.'),
      ];
    } on _RequestFailed catch (error) {
      if (error.statusCode == 401) {
        throw const SavedSearchException(SavedSearchFailure.signInRequired);
      }
      // Row-level security refused it: not a student who finished role
      // selection.
      if (error.statusCode == 403) {
        throw const SavedSearchException(SavedSearchFailure.studentsOnly);
      }
      throw const SavedSearchException(SavedSearchFailure.other);
    } on FormatException {
      throw const SavedSearchException(SavedSearchFailure.other);
    } on Exception {
      throw const SavedSearchException(SavedSearchFailure.network);
    }
  }

  /// The row the server returned for a create or update. There is none when the
  /// saved search was already removed, for example on another device.
  static SavedSearch _onlyRow(List<Map<String, dynamic>> rows) {
    if (rows.length != 1) {
      throw const SavedSearchException(SavedSearchFailure.other);
    }
    return SavedSearch.fromMap(rows.single);
  }

  @override
  Future<List<SavedSearch>> list() async {
    final rows = await _send('GET', {
      'select': _columns,
      'order': 'created_at.desc',
    });
    return rows.map(SavedSearch.fromMap).toList(growable: false);
  }

  @override
  Future<SavedSearch> create(SavedSearchInput input) async {
    final rows = await _send('POST', {
      'select': _columns,
    }, body: SavedSearch.inputToMap(input));
    return _onlyRow(rows);
  }

  @override
  Future<SavedSearch> update(String id, SavedSearchInput input) async {
    final rows = await _send('PATCH', {
      'select': _columns,
      'id': 'eq.$id',
    }, body: SavedSearch.inputToMap(input));
    return _onlyRow(rows);
  }

  @override
  Future<void> delete(String id) async {
    await _send('DELETE', {'id': 'eq.$id'}, returnRows: false);
  }
}
