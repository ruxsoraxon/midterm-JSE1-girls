import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../listing_form/listing_form_data.dart';
import '../listing_form/listing_photo_image.dart';
import '../listing_form/listing_photo_picker.dart';
import '../listing_form/listing_preview_screen.dart';
import 'landlord_only_screen.dart';
import 'listing_draft.dart';
import 'listing_photo_storage.dart';

class ManagePhotosScreen extends ConsumerStatefulWidget {
  const ManagePhotosScreen({super.key, this.photoPicker});

  final ListingPhotoPicker? photoPicker;

  @override
  ConsumerState<ManagePhotosScreen> createState() => _ManagePhotosScreenState();
}

class _ManagePhotosScreenState extends ConsumerState<ManagePhotosScreen> {
  late final ListingPhotoPicker _photoPicker =
      widget.photoPicker ?? GalleryListingPhotoPicker();

  bool _uploading = false;
  double _uploadProgress = 0;
  String? _errorMessage;

  Future<void> _addPhotos(AuthSession session) async {
    if (_uploading) {
      return;
    }
    final currentUrls = ref.read(listingDraftProvider).uploadedPhotoUrls;
    final remaining = maxListingPhotos - currentUrls.length;
    if (remaining <= 0) {
      setState(() => _errorMessage = 'You can upload up to 5 photos.');
      return;
    }

    final List<ListingPhoto> picked;
    try {
      picked = await _photoPicker.pickPhotos(limit: remaining);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Could not open the photo picker.');
      return;
    }
    if (!mounted || picked.isEmpty) {
      return;
    }

    final toUpload = picked.take(remaining).toList(growable: false);
    final storage = ref.read(listingPhotoStorageProvider);
    final scopeId = ref.read(listingDraftProvider).editingListingId ?? 'draft';

    setState(() {
      _uploading = true;
      _uploadProgress = 0;
      _errorMessage = null;
    });

    try {
      for (var i = 0; i < toUpload.length; i++) {
        final uploaded = await storage.uploadPhoto(
          session: session,
          scopeId: scopeId,
          photo: toUpload[i],
          onProgress: (progress) {
            if (!mounted) return;
            setState(() {
              _uploadProgress = (i + progress) / toUpload.length;
            });
          },
        );
        if (!mounted) return;
        ref
            .read(listingDraftProvider.notifier)
            .addUploadedPhotoUrl(uploaded.url);
      }
    } on ListingPhotoStorageException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Could not upload photo. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
          _uploadProgress = 0;
        });
      }
    }
  }

  Future<void> _removePhoto(AuthSession session, int index, String url) async {
    if (_uploading) {
      return;
    }
    setState(() => _errorMessage = null);
    final isExistingPhoto = ref
        .read(listingDraftProvider)
        .initialPhotoUrls
        .contains(url);
    if (isExistingPhoto) {
      // Defer deleting existing storage objects until the listing save succeeds.
      ref.read(listingDraftProvider.notifier).removeUploadedPhotoAt(index);
      return;
    }
    try {
      await ref
          .read(listingPhotoStorageProvider)
          .deletePhoto(session: session, pathOrUrl: url);
      if (!mounted) return;
      ref.read(listingDraftProvider.notifier).removeUploadedPhotoAt(index);
    } on ListingPhotoStorageException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Could not remove photo. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    if (session == null || session.role != UserRole.landlord) {
      return const LandlordOnlyScreen(title: 'Manage photos');
    }

    final draft = ref.watch(listingDraftProvider);
    final urls = draft.uploadedPhotoUrls;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage photos')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Photos (${urls.length}/$maxListingPhotos)',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Upload up to 5 photos. Only uploaded photo links and order are '
              'saved with your listing.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('manage_photos_add_button'),
              onPressed: _uploading || urls.length >= maxListingPhotos
                  ? null
                  : () => _addPhotos(session),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(_uploading ? 'Uploading...' : 'Add photos'),
            ),
            if (_uploading) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                key: const Key('manage_photos_progress'),
                value: _uploadProgress > 0 ? _uploadProgress : null,
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                key: const Key('manage_photos_error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            if (urls.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No photos uploaded yet.',
                  key: Key('manage_photos_empty'),
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (var i = 0; i < urls.length; i++)
                Card(
                  key: Key('manage_photo_item_$i'),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: ListingPhotoImage(photoUrl: urls[i]),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            i == 0 ? 'Cover photo (#1)' : 'Photo #${i + 1}',
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        IconButton(
                          key: Key('manage_move_up_$i'),
                          tooltip: 'Move up',
                          onPressed: i == 0 || _uploading
                              ? null
                              : () => ref
                                    .read(listingDraftProvider.notifier)
                                    .reorderUploadedPhotos(i, i - 1),
                          icon: const Icon(Icons.arrow_upward),
                        ),
                        IconButton(
                          key: Key('manage_move_down_$i'),
                          tooltip: 'Move down',
                          onPressed: i == urls.length - 1 || _uploading
                              ? null
                              : () => ref
                                    .read(listingDraftProvider.notifier)
                                    .reorderUploadedPhotos(i, i + 2),
                          icon: const Icon(Icons.arrow_downward),
                        ),
                        IconButton(
                          key: Key('manage_remove_photo_$i'),
                          tooltip: 'Remove photo',
                          onPressed: _uploading
                              ? null
                              : () => _removePhoto(session, i, urls[i]),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('manage_photos_continue_button'),
              onPressed: _uploading
                  ? null
                  : () => context.pushNamed(
                      'listing-preview',
                      extra: ListingPreviewArgs(
                        data: draft.toListingFormData(),
                        enablePublish: true,
                      ),
                    ),
              child: const Text('Review and publish'),
            ),
          ],
        ),
      ),
    );
  }
}
