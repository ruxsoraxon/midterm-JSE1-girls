import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../landlord_dashboard/listing_photo_storage.dart';

class ListingPhotoImage extends ConsumerWidget {
  const ListingPhotoImage({
    super.key,
    required this.photoUrl,
    this.fit = BoxFit.cover,
  });

  final String photoUrl;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.primaryContainer,
      child: Icon(Icons.home_work_outlined, color: colors.primary, size: 48),
    );

    if (photoUrl.startsWith('sample://')) {
      final bytes = ref
          .watch(sampleListingPhotoStorageProvider)
          .bytesForUrl(photoUrl);
      if (bytes == null) {
        return placeholder;
      }
      return Image.memory(
        bytes,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => placeholder,
      );
    }

    if (photoUrl.startsWith('http://') || photoUrl.startsWith('https://')) {
      return Image.network(
        photoUrl,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => placeholder,
      );
    }

    return Image.asset(
      photoUrl,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}
