import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../listing_form/listing_form_data.dart';
import '../models/listing.dart';

/// Shared in-progress listing state preserved across multi-screen navigation.
class ListingDraft {
  const ListingDraft({
    this.editingListingId,
    this.title = '',
    this.description = '',
    this.district = '',
    this.propertyType = 'Apartment',
    this.roomCount = 1,
    this.audience = ListingAudience.studentsWelcome,
    this.photos = const [],
    this.uploadedPhotoUrls = const [],
    this.initialPhotoUrls = const [],
    this.pendingDeletedPhotoUrls = const [],
    this.address = '',
    this.latitude,
    this.longitude,
    this.monthlyRentUzs,
    this.amenities = const [],
    this.isAvailable = true,
    this.contactPhone = '',
  });

  final String? editingListingId;
  final String title;
  final String description;
  final String district;
  final String propertyType;
  final int roomCount;
  final ListingAudience audience;
  final List<ListingPhoto> photos;
  final List<String> uploadedPhotoUrls;
  final List<String> initialPhotoUrls;
  final List<String> pendingDeletedPhotoUrls;
  final String address;
  final double? latitude;
  final double? longitude;
  final int? monthlyRentUzs;
  final List<String> amenities;
  final bool isAvailable;
  final String contactPhone;

  bool get isEditing => editingListingId != null;

  bool get hasValidCoordinates => latitude != null && longitude != null;

  factory ListingDraft.fromListing(
    Listing listing, {
    String contactPhone = '',
  }) {
    return ListingDraft(
      editingListingId: listing.id,
      title: listing.title,
      description: listing.description,
      district: listing.district,
      propertyType: listing.propertyType,
      roomCount: listing.roomCount,
      audience: listing.forWhom,
      uploadedPhotoUrls: List<String>.unmodifiable(listing.photoUrls),
      initialPhotoUrls: List<String>.unmodifiable(listing.photoUrls),
      address: listing.address,
      latitude: listing.latitude,
      longitude: listing.longitude,
      monthlyRentUzs: listing.monthlyRentUzs,
      amenities: List<String>.unmodifiable(listing.amenities),
      isAvailable: listing.isAvailable,
      contactPhone: contactPhone,
    );
  }

  ListingFormData toListingFormData() {
    final formAudience = switch (audience) {
      ListingAudience.studentsWelcome => ListingFormAudience.studentsWelcome,
      ListingAudience.girls => ListingFormAudience.girls,
      ListingAudience.boys => ListingFormAudience.boys,
    };
    return ListingFormData(
      title: title,
      district: district,
      address: address,
      propertyType: propertyType,
      roomCount: roomCount,
      monthlyRentUzs: monthlyRentUzs ?? 0,
      audience: formAudience,
      description: description,
      photos: photos,
    );
  }

  ListingDraft copyWith({
    String? editingListingId,
    bool clearEditingListingId = false,
    String? title,
    String? description,
    String? district,
    String? propertyType,
    int? roomCount,
    ListingAudience? audience,
    List<ListingPhoto>? photos,
    List<String>? uploadedPhotoUrls,
    List<String>? initialPhotoUrls,
    List<String>? pendingDeletedPhotoUrls,
    String? address,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
    int? monthlyRentUzs,
    bool clearMonthlyRent = false,
    List<String>? amenities,
    bool? isAvailable,
    String? contactPhone,
  }) {
    return ListingDraft(
      editingListingId: clearEditingListingId
          ? null
          : (editingListingId ?? this.editingListingId),
      title: title ?? this.title,
      description: description ?? this.description,
      district: district ?? this.district,
      propertyType: propertyType ?? this.propertyType,
      roomCount: roomCount ?? this.roomCount,
      audience: audience ?? this.audience,
      photos: photos ?? this.photos,
      uploadedPhotoUrls: uploadedPhotoUrls ?? this.uploadedPhotoUrls,
      initialPhotoUrls: initialPhotoUrls ?? this.initialPhotoUrls,
      pendingDeletedPhotoUrls:
          pendingDeletedPhotoUrls ?? this.pendingDeletedPhotoUrls,
      address: address ?? this.address,
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
      monthlyRentUzs: clearMonthlyRent
          ? null
          : (monthlyRentUzs ?? this.monthlyRentUzs),
      amenities: amenities ?? this.amenities,
      isAvailable: isAvailable ?? this.isAvailable,
      contactPhone: contactPhone ?? this.contactPhone,
    );
  }
}

class ListingDraftNotifier extends Notifier<ListingDraft> {
  @override
  ListingDraft build() => const ListingDraft();

  void saveFormData(ListingFormData data) {
    final audience = switch (data.audience) {
      ListingFormAudience.studentsWelcome => ListingAudience.studentsWelcome,
      ListingFormAudience.girls => ListingAudience.girls,
      ListingFormAudience.boys => ListingAudience.boys,
    };
    updateDetails(
      title: data.title,
      description: data.description,
      district: data.district,
      propertyType: data.propertyType,
      roomCount: data.roomCount,
      audience: audience,
      photos: data.photos,
      address: data.address,
    );
    state = state.copyWith(monthlyRentUzs: data.monthlyRentUzs);
  }

  void updateDetails({
    required String title,
    required String description,
    required String district,
    required String propertyType,
    required int roomCount,
    required ListingAudience audience,
    required List<ListingPhoto> photos,
    String? address,
  }) {
    state = state.copyWith(
      title: title.trim(),
      description: description.trim(),
      district: district.trim(),
      propertyType: propertyType,
      roomCount: roomCount,
      audience: audience,
      photos: List<ListingPhoto>.unmodifiable(photos),
      address: address != null ? address.trim() : state.address,
    );
  }

  void updateLocation({
    required String address,
    required double? latitude,
    required double? longitude,
  }) {
    state = state.copyWith(
      address: address.trim(),
      latitude: latitude,
      longitude: longitude,
      clearCoordinates: latitude == null || longitude == null,
    );
  }

  void updateRentAndAmenities({
    required int? monthlyRentUzs,
    required List<String> amenities,
    required bool isAvailable,
    required String contactPhone,
  }) {
    state = state.copyWith(
      monthlyRentUzs: monthlyRentUzs,
      clearMonthlyRent: monthlyRentUzs == null,
      amenities: List<String>.unmodifiable(amenities),
      isAvailable: isAvailable,
      contactPhone: contactPhone.trim(),
    );
  }

  void setUploadedPhotoUrls(List<String> urls) {
    state = state.copyWith(
      uploadedPhotoUrls: List<String>.unmodifiable(urls.take(maxListingPhotos)),
    );
  }

  void addUploadedPhotoUrl(String url) {
    if (state.uploadedPhotoUrls.length >= maxListingPhotos) {
      return;
    }
    state = state.copyWith(
      uploadedPhotoUrls: List<String>.unmodifiable([
        ...state.uploadedPhotoUrls,
        url,
      ]),
    );
  }

  void removeUploadedPhotoAt(int index) {
    if (index < 0 || index >= state.uploadedPhotoUrls.length) {
      return;
    }
    final next = [...state.uploadedPhotoUrls];
    final removed = next.removeAt(index);
    final pending = [...state.pendingDeletedPhotoUrls];
    if (state.initialPhotoUrls.contains(removed) &&
        !pending.contains(removed)) {
      pending.add(removed);
    }
    state = state.copyWith(
      uploadedPhotoUrls: List<String>.unmodifiable(next),
      pendingDeletedPhotoUrls: List<String>.unmodifiable(pending),
    );
  }

  void reorderUploadedPhotos(int oldIndex, int newIndex) {
    final current = state.uploadedPhotoUrls;
    if (oldIndex < 0 ||
        oldIndex >= current.length ||
        newIndex < 0 ||
        newIndex > current.length) {
      return;
    }
    final next = [...current];
    var target = newIndex;
    if (oldIndex < target) {
      target -= 1;
    }
    if (target < 0 || target >= next.length) {
      return;
    }
    final item = next.removeAt(oldIndex);
    next.insert(target, item);
    state = state.copyWith(uploadedPhotoUrls: List<String>.unmodifiable(next));
  }

  void startNewDraft({String contactPhone = ''}) {
    state = ListingDraft(contactPhone: contactPhone.trim());
  }

  void loadExistingListing(Listing listing, {String contactPhone = ''}) {
    state = ListingDraft.fromListing(
      listing,
      contactPhone: contactPhone.trim(),
    );
  }

  void clear() {
    state = const ListingDraft();
  }
}

final listingDraftProvider =
    NotifierProvider<ListingDraftNotifier, ListingDraft>(
      ListingDraftNotifier.new,
    );
