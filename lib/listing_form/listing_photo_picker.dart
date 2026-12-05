import 'package:image_picker/image_picker.dart';

import 'listing_form_data.dart';

abstract class ListingPhotoPicker {
  Future<List<ListingPhoto>> pickPhotos({required int limit});
}

class GalleryListingPhotoPicker implements ListingPhotoPicker {
  GalleryListingPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  static const double _maxDimension = 1024;
  static const int _quality = 80;

  final ImagePicker _picker;

  @override
  Future<List<ListingPhoto>> pickPhotos({required int limit}) async {
    final List<XFile> files;
    if (limit < 2) {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _maxDimension,
        maxHeight: _maxDimension,
        imageQuality: _quality,
      );
      files = [?file];
    } else {
      files = await _picker.pickMultiImage(
        maxWidth: _maxDimension,
        maxHeight: _maxDimension,
        imageQuality: _quality,
        limit: limit,
      );
    }

    return [
      for (final file in files.take(limit))
        ListingPhoto(name: file.name, bytes: await file.readAsBytes()),
    ];
  }
}
