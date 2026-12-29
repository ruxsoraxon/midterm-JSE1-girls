import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/data/supabase_listing_repository.dart';
import 'package:real_landlords_for_students/landlord_dashboard/listing_draft.dart';
import 'package:real_landlords_for_students/landlord_dashboard/listing_photo_storage.dart';
import 'package:real_landlords_for_students/listing_form/listing_form_data.dart';
import 'package:real_landlords_for_students/models/listing.dart';

const _landlordSession = AuthSession(
  userId: 'landlord-1',
  email: 'ali@example.com',
  role: UserRole.landlord,
  roleSelected: true,
  accessToken: 'token-123',
);

const _studentSession = AuthSession(
  userId: 'student-1',
  email: 'sara@example.com',
  role: UserRole.student,
  roleSelected: true,
  accessToken: 'token-456',
);

ListingPhoto _photo(String name) =>
    ListingPhoto(name: name, bytes: Uint8List.fromList([1, 2, 3, 4]));

void main() {
  group('SampleListingPhotoStorage', () {
    test('uploads and deletes bytes in memory with progress', () async {
      final storage = SampleListingPhotoStorage();
      final progressUpdates = <double>[];

      final uploaded = await storage.uploadPhoto(
        session: _landlordSession,
        scopeId: 'draft-1',
        photo: _photo('room 1.png'),
        onProgress: progressUpdates.add,
      );

      expect(uploaded.url, startsWith('sample://listing-photos/landlord-1/'));
      expect(storage.bytesForUrl(uploaded.url), isNotNull);
      expect(progressUpdates.last, 1.0);

      await storage.deletePhoto(
        session: _landlordSession,
        pathOrUrl: uploaded.url,
      );
      expect(storage.bytesForUrl(uploaded.url), isNull);
    });
  });

  group('SupabaseListingPhotoStorage', () {
    const config = SupabaseConfig(
      url: 'https://example.supabase.co',
      publishableKey: 'pub-key',
    );

    test('uploads photo bytes and returns public URL', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"Key":"ok"}', 200);
      });
      final storage = SupabaseListingPhotoStorage(
        config: config,
        client: client,
      );

      final uploaded = await storage.uploadPhoto(
        session: _landlordSession,
        scopeId: 'draft-1',
        photo: _photo('bedroom.jpg'),
      );

      expect(captured.method, 'POST');
      expect(
        captured.url.toString(),
        contains('/storage/v1/object/listing-photos/landlord-1/draft-1/'),
      );
      expect(captured.headers['Authorization'], 'Bearer token-123');
      expect(captured.headers['Content-Type'], 'image/jpeg');
      expect(
        uploaded.url,
        startsWith(
          'https://example.supabase.co/storage/v1/object/public/listing-photos/',
        ),
      );
    });

    test('rejects non-landlord uploads and maps 401/500 errors', () async {
      final storage401 = SupabaseListingPhotoStorage(
        config: config,
        client: MockClient((_) async => http.Response('Unauthorized', 401)),
      );
      await expectLater(
        storage401.uploadPhoto(
          session: _studentSession,
          scopeId: 'draft-1',
          photo: _photo('room.png'),
        ),
        throwsA(
          isA<ListingPhotoStorageException>().having(
            (e) => e.message,
            'message',
            'Only landlords can upload listing photos.',
          ),
        ),
      );

      await expectLater(
        storage401.uploadPhoto(
          session: _landlordSession,
          scopeId: 'draft-1',
          photo: _photo('room.png'),
        ),
        throwsA(
          isA<ListingPhotoStorageException>().having(
            (e) => e.message,
            'message',
            'Your session expired. Please sign in again.',
          ),
        ),
      );

      final storage500 = SupabaseListingPhotoStorage(
        config: config,
        client: MockClient((_) async => http.Response('Error', 500)),
      );
      await expectLater(
        storage500.uploadPhoto(
          session: _landlordSession,
          scopeId: 'draft-1',
          photo: _photo('room.png'),
        ),
        throwsA(isA<ListingPhotoStorageException>()),
      );
    });

    test('deletes photo by public URL', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('', 200);
      });
      final storage = SupabaseListingPhotoStorage(
        config: config,
        client: client,
      );

      await storage.deletePhoto(
        session: _landlordSession,
        pathOrUrl: 'https://example.supabase.co/storage/v1/object/public/listing-photos/landlord-1/draft-1/a.png',
      );

      expect(captured.method, 'DELETE');
      expect(
        captured.url.toString(),
        'https://example.supabase.co/storage/v1/object/listing-photos/landlord-1/draft-1/a.png',
      );
    });
  });

  group('ListingDraftNotifier uploaded photos', () {
    test('adds, reorders, removes, and caps at 5 uploaded photos', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(listingDraftProvider.notifier);

      for (var i = 0; i < 6; i++) {
        notifier.addUploadedPhotoUrl('https://cdn.example/p$i.jpg');
      }
      expect(container.read(listingDraftProvider).uploadedPhotoUrls, [
        'https://cdn.example/p0.jpg',
        'https://cdn.example/p1.jpg',
        'https://cdn.example/p2.jpg',
        'https://cdn.example/p3.jpg',
        'https://cdn.example/p4.jpg',
      ]);

      notifier.reorderUploadedPhotos(0, 3);
      expect(container.read(listingDraftProvider).uploadedPhotoUrls.take(3), [
        'https://cdn.example/p1.jpg',
        'https://cdn.example/p2.jpg',
        'https://cdn.example/p0.jpg',
      ]);

      notifier.removeUploadedPhotoAt(1);
      expect(container.read(listingDraftProvider).uploadedPhotoUrls.length, 4);
      expect(
        container
            .read(listingDraftProvider)
            .uploadedPhotoUrls
            .contains('https://cdn.example/p2.jpg'),
        isFalse,
      );
    });

    test('loadExistingListing preserves existing photoUrls in order', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(listingDraftProvider.notifier);

      notifier.loadExistingListing(
        Listing(
          id: 'l1',
          landlordId: 'landlord-1',
          title: 'Sunny Room',
          description: 'Clean room near metro.',
          district: 'Chilonzor',
          address: 'St. 1',
          monthlyRentUzs: 2500000,
          roomCount: 1,
          propertyType: 'Private Room',
          amenities: const ['Wi-Fi'],
          photoUrls: const [
            'https://cdn.example/1.jpg',
            'https://cdn.example/2.jpg',
          ],
          isAvailable: true,
          createdAt: DateTime(2026, 12, 1),
          latitude: 41.31,
          longitude: 69.28,
        ),
      );

      expect(container.read(listingDraftProvider).uploadedPhotoUrls, [
        'https://cdn.example/1.jpg',
        'https://cdn.example/2.jpg',
      ]);
    });
  });
}
