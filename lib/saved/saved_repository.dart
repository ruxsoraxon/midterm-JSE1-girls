import 'package:shared_preferences/shared_preferences.dart';

import '../auth/auth_models.dart';
import '../data/supabase_listing_repository.dart';

abstract class SavedListingsRepository {
  Future<Set<String>> loadSavedIds({AuthSession? session});
  Future<void> saveListing(String listingId, {AuthSession? session});
  Future<void> unsaveListing(String listingId, {AuthSession? session});
}

class LocalSavedListingsRepository implements SavedListingsRepository {
  LocalSavedListingsRepository([this._preferences]);

  final SharedPreferences? _preferences;
  static final Map<String, Set<String>> _fallbackMemory = {};

  String _storageKey(AuthSession? session) {
    final accountKey = session?.userId ?? 'guest';
    return 'saved_listings_$accountKey';
  }

  @override
  Future<Set<String>> loadSavedIds({AuthSession? session}) async {
    final key = _storageKey(session);
    final prefs = _preferences;
    if (prefs != null) {
      final list = prefs.getStringList(key) ?? const <String>[];
      return Set<String>.from(list);
    }
    return Set<String>.from(_fallbackMemory[key] ?? const <String>{});
  }

  @override
  Future<void> saveListing(String listingId, {AuthSession? session}) async {
    final key = _storageKey(session);
    final current = await loadSavedIds(session: session);
    if (!current.add(listingId)) return;
    final prefs = _preferences;
    if (prefs != null) {
      await prefs.setStringList(key, current.toList(growable: false));
    } else {
      _fallbackMemory[key] = current;
    }
  }

  @override
  Future<void> unsaveListing(String listingId, {AuthSession? session}) async {
    final key = _storageKey(session);
    final current = await loadSavedIds(session: session);
    if (!current.remove(listingId)) return;
    final prefs = _preferences;
    if (prefs != null) {
      await prefs.setStringList(key, current.toList(growable: false));
    } else {
      _fallbackMemory[key] = current;
    }
  }
}

class SupabaseSavedListingsRepository implements SavedListingsRepository {
  SupabaseSavedListingsRepository({
    required this.clientFactory,
    LocalSavedListingsRepository? localCache,
  }) : _localCache = localCache ?? LocalSavedListingsRepository();

  final SupabaseRestClient Function(String accessToken) clientFactory;
  final LocalSavedListingsRepository _localCache;

  SupabaseRestClient _requireClient(AuthSession? session) {
    if (session == null || session.userId.isEmpty) {
      throw const SupabaseRestException(401, 'Sign in to sync saved listings.');
    }
    return clientFactory(session.accessToken);
  }

  @override
  Future<Set<String>> loadSavedIds({AuthSession? session}) async {
    if (session == null) {
      return const <String>{};
    }
    final client = _requireClient(session);
    try {
      final rows = await client.select(
        'saved_listings',
        columns: 'listing_id',
        filters: {'user_id': 'eq.${session.userId}'},
        order: 'created_at.desc',
      );
      final ids = rows.map((row) => row['listing_id'] as String).toSet();
      for (final id in ids) {
        await _localCache.saveListing(id, session: session);
      }
      return ids;
    } finally {
      client.close();
    }
  }

  @override
  Future<void> saveListing(String listingId, {AuthSession? session}) async {
    final client = _requireClient(session);
    try {
      await client.insert(
        'saved_listings',
        values: {'user_id': session!.userId, 'listing_id': listingId},
        ignoreDuplicates: true,
      );
      await _localCache.saveListing(listingId, session: session);
    } finally {
      client.close();
    }
  }

  @override
  Future<void> unsaveListing(String listingId, {AuthSession? session}) async {
    final client = _requireClient(session);
    try {
      await client.delete(
        'saved_listings',
        filters: {
          'user_id': 'eq.${session!.userId}',
          'listing_id': 'eq.$listingId',
        },
      );
      await _localCache.unsaveListing(listingId, session: session);
    } finally {
      client.close();
    }
  }
}
