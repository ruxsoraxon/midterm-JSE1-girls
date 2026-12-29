import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/app.dart';
import 'package:real_landlords_for_students/auth/auth_models.dart';
import 'package:real_landlords_for_students/auth/auth_providers.dart';
import 'package:real_landlords_for_students/auth/fake_auth_service.dart';
import 'package:real_landlords_for_students/landlord_dashboard/listing_draft.dart';
import 'package:real_landlords_for_students/landlord_dashboard/listing_photo_storage.dart';
import 'package:real_landlords_for_students/landlord_dashboard/manage_photos_screen.dart';
import 'package:real_landlords_for_students/listing_form/listing_form_data.dart';
import 'package:real_landlords_for_students/listing_form/listing_photo_picker.dart';
import 'package:real_landlords_for_students/listing_form/listing_preview_screen.dart';
import 'package:real_landlords_for_students/models/listing.dart';

final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aW3kAAAAASUVORK5CYII=',
);

ListingPhoto _photo(int index) =>
    ListingPhoto(name: 'room_$index.png', bytes: Uint8List.fromList(_pngBytes));

class _FakePhotoPicker implements ListingPhotoPicker {
  _FakePhotoPicker(this.batches);

  final List<List<ListingPhoto>> batches;
  int _index = 0;

  @override
  Future<List<ListingPhoto>> pickPhotos({required int limit}) async {
    if (_index >= batches.length) return const [];
    return batches[_index++].take(limit).toList(growable: false);
  }
}

class _FakePhotoStorage extends SampleListingPhotoStorage {
  _FakePhotoStorage({this.failUpload = false});

  final bool failUpload;
  final List<String> deletedUrls = [];

  @override
  Future<UploadedListingPhoto> uploadPhoto({
    required AuthSession session,
    required String scopeId,
    required ListingPhoto photo,
    void Function(double progress)? onProgress,
  }) async {
    if (failUpload) {
      throw const ListingPhotoStorageException('Upload failed on storage.');
    }
    return super.uploadPhoto(
      session: session,
      scopeId: scopeId,
      photo: photo,
      onProgress: onProgress,
    );
  }

  @override
  Future<void> deletePhoto({
    required AuthSession session,
    required String pathOrUrl,
  }) async {
    deletedUrls.add(pathOrUrl);
    await super.deletePhoto(session: session, pathOrUrl: pathOrUrl);
  }
}

Future<ProviderContainer> _createSignedInContainer({
  UserRole role = UserRole.landlord,
  _FakePhotoStorage? storage,
}) async {
  final fakeStorage = storage ?? _FakePhotoStorage();
  final container = ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(FakeAuthService()),
      sampleListingPhotoStorageProvider.overrideWithValue(fakeStorage),
      listingPhotoStorageProvider.overrideWithValue(fakeStorage),
    ],
  );
  final notifier = container.read(authSessionProvider.notifier);
  await notifier.signUp(email: 'owner@example.com', password: 'secret123');
  await notifier.selectRole(
    role: role,
    phone: role == UserRole.landlord ? '+998901234567' : null,
  );
  return container;
}

const _sampleFormData = ListingFormData(
  title: 'Sunny 2-room flat',
  district: 'Chilonzor',
  address: 'St. Movarounnahr, 24',
  propertyType: 'Apartment',
  roomCount: 2,
  monthlyRentUzs: 3500000,
  audience: ListingFormAudience.studentsWelcome,
  description: 'Quiet apartment near the metro.',
);

void main() {
  testWidgets('student opens listing gallery from listing details', (
    tester,
  ) async {
    final router = App.createAppRouter(initialLocation: '/listings/listing_1');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: App(router: router)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('view_gallery_button')));
    await tester.pumpAndSettle();

    expect(find.text('Listing photos'), findsOneWidget);
    expect(find.byKey(const Key('gallery_page_indicator')), findsOneWidget);
  });

  testWidgets('non-landlord cannot open owner manage-photos screen', (
    tester,
  ) async {
    final container = await _createSignedInContainer(role: UserRole.student);
    addTearDown(container.dispose);

    final router = App.createAppRouter(
      initialLocation: '/dashboard/new/photos',
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: App(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Landlord account required'), findsOneWidget);
    expect(find.byKey(const Key('manage_photos_add_button')), findsNothing);
  });

  testWidgets('manage photos shows error when upload fails', (tester) async {
    final failingStorage = _FakePhotoStorage(failUpload: true);
    final failContainer = await _createSignedInContainer(
      storage: failingStorage,
    );
    addTearDown(failContainer.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: failContainer,
        child: MaterialApp(
          home: ManagePhotosScreen(
            photoPicker: _FakePhotoPicker([
              [_photo(0)],
            ]),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('manage_photos_add_button')));
    await tester.pumpAndSettle();

    expect(find.text('Upload failed on storage.'), findsOneWidget);
    expect(failContainer.read(listingDraftProvider).uploadedPhotoUrls, isEmpty);
  });

  testWidgets('manage photos uploads, reorders, and removes photos', (
    tester,
  ) async {
    final storage = _FakePhotoStorage();
    final container = await _createSignedInContainer(storage: storage);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: ManagePhotosScreen(
            photoPicker: _FakePhotoPicker([
              [_photo(0), _photo(1)],
            ]),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('manage_photos_add_button')));
    await tester.pumpAndSettle();

    expect(find.text('Photos (2/5)'), findsOneWidget);
    final beforeReorder = container
        .read(listingDraftProvider)
        .uploadedPhotoUrls;
    expect(beforeReorder.length, 2);

    await tester.tap(find.byKey(const Key('manage_move_down_0')));
    await tester.pumpAndSettle();
    final afterReorder = container.read(listingDraftProvider).uploadedPhotoUrls;
    expect(afterReorder, [beforeReorder[1], beforeReorder[0]]);

    await tester.tap(find.byKey(const Key('manage_remove_photo_0')));
    await tester.pumpAndSettle();
    expect(find.text('Photos (1/5)'), findsOneWidget);
    expect(storage.deletedUrls, [beforeReorder[1]]);
  });

  testWidgets('preview publish validates coordinates, phone, and ownership', (
    tester,
  ) async {
    final container = await _createSignedInContainer();
    addTearDown(container.dispose);
    final draft = container.read(listingDraftProvider.notifier);
    draft.saveFormData(_sampleFormData);
    draft.updateRentAndAmenities(
      monthlyRentUzs: 3500000,
      amenities: const ['Wi-Fi'],
      isAvailable: true,
      contactPhone: '',
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: ListingPreviewScreen(
            data: _sampleFormData,
            enablePublish: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('preview_publish_button')));
    await tester.tap(find.byKey(const Key('preview_publish_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Select a pin on the map or enter valid Tashkent coordinates.'),
      findsOneWidget,
    );

    draft.updateLocation(
      address: 'St. Movarounnahr, 24',
      latitude: 41.3407,
      longitude: 69.2878,
    );
    await tester.tap(find.byKey(const Key('preview_publish_button')));
    await tester.pumpAndSettle();
    expect(find.text('Phone number is required.'), findsOneWidget);

    draft.loadExistingListing(
      Listing(
        id: 'listing_1',
        landlordId: 'landlord_1',
        title: _sampleFormData.title,
        description: _sampleFormData.description,
        district: _sampleFormData.district,
        address: _sampleFormData.address,
        monthlyRentUzs: _sampleFormData.monthlyRentUzs,
        roomCount: _sampleFormData.roomCount,
        propertyType: _sampleFormData.propertyType,
        amenities: const ['Wi-Fi'],
        photoUrls: const [],
        isAvailable: true,
        createdAt: DateTime(2026, 12, 1),
        latitude: 41.3407,
        longitude: 69.2878,
      ),
      contactPhone: '+998901234567',
    );
    await tester.tap(find.byKey(const Key('preview_publish_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Only the listing owner can publish this listing.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'preview publishes listing, shows confirmation, and links to details',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final storage = _FakePhotoStorage();
      final container = await _createSignedInContainer(storage: storage);
      addTearDown(container.dispose);

      final session = container.read(authSessionProvider)!;
      final uploaded = await storage.uploadPhoto(
        session: session,
        scopeId: 'draft',
        photo: _photo(0),
      );
      final draft = container.read(listingDraftProvider.notifier);
      draft.saveFormData(_sampleFormData);
      draft.updateLocation(
        address: 'St. Movarounnahr, 24',
        latitude: 41.3407,
        longitude: 69.2878,
      );
      draft.updateRentAndAmenities(
        monthlyRentUzs: 3500000,
        amenities: const ['Wi-Fi'],
        isAvailable: true,
        contactPhone: '+998901234567',
      );
      draft.addUploadedPhotoUrl(uploaded.url);

      final router = App.createAppRouter(
        initialLocation: '/listings/new/preview',
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: App(router: router),
        ),
      );
      router.goNamed(
        'listing-preview',
        extra: const ListingPreviewArgs(
          data: _sampleFormData,
          enablePublish: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('preview_uploaded_photo_0')), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('preview_publish_button')),
      );
      await tester.tap(find.byKey(const Key('preview_publish_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('preview_publish_confirmation')),
        findsOneWidget,
      );
      expect(find.text('Listing published!'), findsOneWidget);

      await tester.tap(find.byKey(const Key('view_published_listing_button')));
      await tester.pumpAndSettle();

      expect(find.text('Room details'), findsOneWidget);
      expect(find.text('Sunny 2-room flat'), findsOneWidget);

      await tester.tap(find.byKey(const Key('view_gallery_button')));
      await tester.pumpAndSettle();

      expect(find.text('Listing photos'), findsOneWidget);
      expect(find.text('1 / 1'), findsOneWidget);
    },
  );

  testWidgets(
    'editing existing listing defers photo deletion on cancel/failure and deletes after save',
    (tester) async {
      final storage = _FakePhotoStorage();
      final container = await _createSignedInContainer(storage: storage);
      addTearDown(container.dispose);

      final userId = container.read(authSessionProvider)!.userId;
      final existing = Listing(
        id: 'existing-1',
        landlordId: userId,
        title: _sampleFormData.title,
        description: _sampleFormData.description,
        district: _sampleFormData.district,
        address: _sampleFormData.address,
        monthlyRentUzs: _sampleFormData.monthlyRentUzs,
        roomCount: _sampleFormData.roomCount,
        propertyType: _sampleFormData.propertyType,
        amenities: const ['Wi-Fi'],
        photoUrls: const ['sample://listing-photos/existing_1.png'],
        isAvailable: true,
        createdAt: DateTime(2026, 12, 1),
        latitude: 41.3407,
        longitude: 69.2878,
      );
      container
          .read(listingDraftProvider.notifier)
          .loadExistingListing(existing, contactPhone: '+998901234567');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ManagePhotosScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('manage_remove_photo_0')));
      await tester.pumpAndSettle();

      // Backing out / not saving yet must NOT delete the live storage object.
      expect(storage.deletedUrls, isEmpty);
      expect(container.read(listingDraftProvider).pendingDeletedPhotoUrls, [
        'sample://listing-photos/existing_1.png',
      ]);

      // If publishing fails validation (e.g. missing phone), storage is still untouched.
      container
          .read(listingDraftProvider.notifier)
          .updateRentAndAmenities(
            monthlyRentUzs: 3500000,
            amenities: const ['Wi-Fi'],
            isAvailable: true,
            contactPhone: '',
          );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ListingPreviewScreen(
              data: _sampleFormData,
              enablePublish: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('preview_publish_button')),
      );
      await tester.tap(find.byKey(const Key('preview_publish_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('preview_publish_error')), findsOneWidget);
      expect(storage.deletedUrls, isEmpty);

      // Once saving succeeds, the deferred deletion runs.
      container
          .read(listingDraftProvider.notifier)
          .updateRentAndAmenities(
            monthlyRentUzs: 3500000,
            amenities: const ['Wi-Fi'],
            isAvailable: true,
            contactPhone: '+998901234567',
          );
      await tester.tap(find.byKey(const Key('preview_publish_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('preview_publish_confirmation')),
        findsOneWidget,
      );
      expect(storage.deletedUrls, ['sample://listing-photos/existing_1.png']);
    },
  );
}
