import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/listing_repository.dart';
import '../listing_form/listing_photo_image.dart';

class ListingGalleryScreen extends ConsumerStatefulWidget {
  const ListingGalleryScreen({super.key, required this.listingId});

  final String listingId;

  @override
  ConsumerState<ListingGalleryScreen> createState() =>
      _ListingGalleryScreenState();
}

class _ListingGalleryScreenState extends ConsumerState<ListingGalleryScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectPage(int index) {
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final listingState = ref.watch(loadListingByIdProvider(widget.listingId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Listing photos')),
      body: SafeArea(
        top: false,
        child: listingState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load listing photos.'),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(loadListingByIdProvider(widget.listingId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (listing) {
            if (listing == null) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('This listing could not be found.'),
                ),
              );
            }

            final photos = listing.photoUrls;
            if (photos.isEmpty) {
              return Center(
                key: const Key('gallery_empty_state'),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.photo_library_outlined,
                        size: 48,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No photos uploaded yet.',
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              );
            }

            final safeIndex = _currentIndex.clamp(0, photos.length - 1);
            return Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    key: const Key('gallery_page_view'),
                    controller: _pageController,
                    itemCount: photos.length,
                    onPageChanged: (index) =>
                        setState(() => _currentIndex = index),
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: ListingPhotoImage(
                          photoUrl: photos[index],
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '${safeIndex + 1} / ${photos.length}',
                    key: const Key('gallery_page_indicator'),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                SizedBox(
                  height: 76,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: photos.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final selected = index == safeIndex;
                      return GestureDetector(
                        key: Key('gallery_thumb_$index'),
                        onTap: () => _selectPage(index),
                        child: Container(
                          width: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: selected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outlineVariant,
                              width: selected ? 2.5 : 1,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: ListingPhotoImage(photoUrl: photos[index]),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
