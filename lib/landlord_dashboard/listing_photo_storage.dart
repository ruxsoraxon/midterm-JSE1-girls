import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_models.dart';
import '../data/supabase_listing_repository.dart';
import '../listing_form/listing_form_data.dart';

class ListingPhotoStorageException implements Exception {
  const ListingPhotoStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class UploadedListingPhoto {
  const UploadedListingPhoto({
    required this.path,
    required this.url,
    required this.name,
  });

  final String path;
  final String url;
  final String name;
}

abstract class ListingPhotoStorage {
  Future<UploadedListingPhoto> uploadPhoto({
    required AuthSession session,
    required String scopeId,
    required ListingPhoto photo,
    void Function(double progress)? onProgress,
  });

  Future<void> deletePhoto({
    required AuthSession session,
    required String pathOrUrl,
  });
}

class SampleListingPhotoStorage implements ListingPhotoStorage {
  final Map<String, Uint8List> _bytesByUrl = {};
  int _counter = 0;

  Uint8List? bytesForUrl(String url) => _bytesByUrl[url];

  @override
  Future<UploadedListingPhoto> uploadPhoto({
    required AuthSession session,
    required String scopeId,
    required ListingPhoto photo,
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(0.3);
    final sanitizedName = _sanitizeFileName(photo.name);
    final objectPath =
        '${session.userId}/$scopeId/${++_counter}_$sanitizedName';
    final url = 'sample://listing-photos/$objectPath';
    _bytesByUrl[url] = photo.bytes;
    onProgress?.call(1.0);
    return UploadedListingPhoto(path: objectPath, url: url, name: photo.name);
  }

  @override
  Future<void> deletePhoto({
    required AuthSession session,
    required String pathOrUrl,
  }) async {
    _bytesByUrl.remove(pathOrUrl);
  }
}

class SupabaseListingPhotoStorage implements ListingPhotoStorage {
  SupabaseListingPhotoStorage({required this.config, http.Client? client})
    : _client = client ?? http.Client();

  static const bucketName = 'listing-photos';

  final SupabaseConfig config;
  final http.Client _client;
  int _counter = 0;

  String get _baseUrl => config.url.endsWith('/')
      ? config.url.substring(0, config.url.length - 1)
      : config.url;

  @override
  Future<UploadedListingPhoto> uploadPhoto({
    required AuthSession session,
    required String scopeId,
    required ListingPhoto photo,
    void Function(double progress)? onProgress,
  }) async {
    if (session.role != UserRole.landlord) {
      throw const ListingPhotoStorageException(
        'Only landlords can upload listing photos.',
      );
    }
    onProgress?.call(0.2);
    final safeName = _sanitizeFileName(photo.name);
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final objectPath =
        '${session.userId}/$scopeId/${timestamp}_${++_counter}_$safeName';
    final uri = Uri.parse(
      '$_baseUrl/storage/v1/object/$bucketName/$objectPath',
    );
    final response = await _client.post(
      uri,
      headers: {
        'apikey': config.publishableKey,
        'Authorization': 'Bearer ${session.accessToken}',
        'Content-Type': _contentTypeFor(safeName),
        'x-upsert': 'true',
      },
      body: photo.bytes,
    );
    if (response.statusCode == 401) {
      throw const ListingPhotoStorageException(
        'Your session expired. Please sign in again.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ListingPhotoStorageException(
        'Could not upload "${photo.name}" (${response.statusCode}).',
      );
    }
    onProgress?.call(1.0);
    final publicUrl =
        '$_baseUrl/storage/v1/object/public/$bucketName/$objectPath';
    return UploadedListingPhoto(
      path: objectPath,
      url: publicUrl,
      name: photo.name,
    );
  }

  @override
  Future<void> deletePhoto({
    required AuthSession session,
    required String pathOrUrl,
  }) async {
    if (session.role != UserRole.landlord) {
      throw const ListingPhotoStorageException(
        'Only landlords can remove listing photos.',
      );
    }
    final objectPath = _extractObjectPath(pathOrUrl);
    if (objectPath == null || objectPath.isEmpty) {
      return;
    }
    final uri = Uri.parse(
      '$_baseUrl/storage/v1/object/$bucketName/$objectPath',
    );
    final response = await _client.delete(
      uri,
      headers: {
        'apikey': config.publishableKey,
        'Authorization': 'Bearer ${session.accessToken}',
      },
    );
    if (response.statusCode == 401) {
      throw const ListingPhotoStorageException(
        'Your session expired. Please sign in again.',
      );
    }
    if (response.statusCode < 200 ||
        (response.statusCode >= 300 && response.statusCode != 404)) {
      throw ListingPhotoStorageException(
        'Could not remove photo (${response.statusCode}).',
      );
    }
  }

  String? _extractObjectPath(String pathOrUrl) {
    const marker = '/storage/v1/object/public/$bucketName/';
    final index = pathOrUrl.indexOf(marker);
    if (index >= 0) {
      return pathOrUrl.substring(index + marker.length);
    }
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return null;
    }
    return pathOrUrl;
  }
}

String _sanitizeFileName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    return 'photo.jpg';
  }
  return trimmed.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
}

String _contentTypeFor(String filename) {
  final lower = filename.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}

final sampleListingPhotoStorageProvider = Provider<SampleListingPhotoStorage>((
  ref,
) {
  return SampleListingPhotoStorage();
});

final listingPhotoStorageProvider = Provider<ListingPhotoStorage>((ref) {
  final config = ref.watch(supabaseConfigProvider);
  if (config == null) {
    return ref.watch(sampleListingPhotoStorageProvider);
  }
  return SupabaseListingPhotoStorage(config: config);
});
