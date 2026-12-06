import 'package:flutter/material.dart';

import 'listing_form_data.dart';

class ListingPhotoStrip extends StatelessWidget {
  const ListingPhotoStrip({super.key, required this.photos, this.onRemove});

  final List<ListingPhoto> photos;
  final ValueChanged<int>? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final remove = onRemove;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < photos.length; i++)
          SizedBox(
            key: Key('photo_thumb_$i'),
            width: 96,
            height: 96,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    photos[i].bytes,
                    fit: BoxFit.cover,
                    cacheWidth: 192,
                    errorBuilder: (context, error, stackTrace) => ColoredBox(
                      color: colors.primaryContainer,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ),
                if (remove != null)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton.filledTonal(
                      key: Key('remove_photo_$i'),
                      tooltip: 'Remove photo',
                      iconSize: 16,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close),
                      onPressed: () => remove(i),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
