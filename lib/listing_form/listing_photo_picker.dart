import 'package:image_picker/image_picker.dart';

import 'listing_form_data.dart';

abstract class ListingPhotoPicker {
  Future<List<ListingPhoto>> pickPhotos();
}

class GalleryListingPhotoPicker implements ListingPhotoPicker {
  GalleryListingPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<List<ListingPhoto>> pickPhotos() async {
    final files = await _picker.pickMultiImage();
    return [
      for (final file in files)
        ListingPhoto(name: file.name, bytes: await file.readAsBytes()),
    ];
  }
}
