import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../data/listing_repository.dart';
import '../formatters.dart';
import '../landlord_dashboard/landlord_listing_validators.dart';
import '../landlord_dashboard/landlord_listings_repository.dart';
import '../landlord_dashboard/listing_draft.dart';
import '../landlord_dashboard/listing_photo_storage.dart';
import '../models/listing.dart';
import 'listing_form_data.dart';
import 'listing_photo_image.dart';
import 'listing_photo_strip.dart';

class ListingPreviewArgs {
  const ListingPreviewArgs({required this.data, this.enablePublish = false});

  final ListingFormData data;
  final bool enablePublish;
}

class ListingPreviewScreen extends StatelessWidget {
  const ListingPreviewScreen({
    super.key,
    this.data,
    this.enablePublish = false,
  });

  final ListingFormData? data;
  final bool enablePublish;

  @override
  Widget build(BuildContext context) {
    final formData = data;
    return Scaffold(
      appBar: AppBar(title: const Text('Preview room')),
      body: SafeArea(
        top: false,
        child: formData == null
            ? const _PreviewUnavailable()
            : _PreviewContent(data: formData, enablePublish: enablePublish),
      ),
    );
  }
}

class _PreviewUnavailable extends StatelessWidget {
  const _PreviewUnavailable();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Preview unavailable. Submit the form to see a preview.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.goNamed('create-listing'),
              child: const Text('Return to the form'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewContent extends StatelessWidget {
  const _PreviewContent({required this.data, required this.enablePublish});

  final ListingFormData data;
  final bool enablePublish;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(data.title, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          '${data.district} · ${data.propertyType}',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          formatRentUzs(data.monthlyRentUzs),
          style: theme.textTheme.titleLarge?.copyWith(color: colors.primary),
        ),
        const SizedBox(height: 20),
        _PreviewRow(label: 'Address', value: data.address),
        _PreviewRow(label: 'Rooms', value: '${data.roomCount}'),
        _PreviewRow(
          label: 'Who it is for',
          value: _sharedAudience(data.audience).label,
        ),
        _PreviewRow(label: 'Description', value: data.description),
        if (!enablePublish) ...[
          Text('Photos', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          if (data.photos.isEmpty)
            Text('No photos selected.', style: theme.textTheme.bodyLarge)
          else
            ListingPhotoStrip(photos: data.photos),
          const SizedBox(height: 16),
          Text(
            'Preview only. This room has not been saved or published.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.goNamed('create-listing');
              }
            },
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit listing'),
          ),
        ] else
          const _PublishSection(),
      ],
    );
  }
}

class _PublishSection extends ConsumerStatefulWidget {
  const _PublishSection();

  @override
  ConsumerState<_PublishSection> createState() => _PublishSectionState();
}

class _PublishSectionState extends ConsumerState<_PublishSection> {
  bool _publishing = false;
  String? _errorMessage;
  Listing? _publishedListing;

  String? _validateDraft(AuthSession? session, ListingDraft draft) {
    if (session == null || session.role != UserRole.landlord) {
      return 'Only the listing owner can publish this listing.';
    }
    if (draft.title.trim().isEmpty ||
        draft.district.trim().isEmpty ||
        draft.address.trim().isEmpty ||
        draft.monthlyRentUzs == null ||
        draft.monthlyRentUzs! <= 0 ||
        draft.amenities.isEmpty) {
      return 'Complete the room details, rent, and amenities before publishing.';
    }
    final coordError = LandlordListingValidators.validateCoordinates(
      latitude: draft.latitude,
      longitude: draft.longitude,
    );
    if (coordError != null) {
      return coordError;
    }
    final phoneError = LandlordListingValidators.validatePublishPhone(
      draft.contactPhone,
    );
    if (phoneError != null) {
      return phoneError;
    }
    return null;
  }

  Future<void> _publish() async {
    if (_publishing) {
      return;
    }
    final session = ref.read(authSessionProvider);
    final draft = ref.read(listingDraftProvider);
    final validationError = _validateDraft(session, draft);
    if (validationError != null) {
      setState(() => _errorMessage = validationError);
      return;
    }

    setState(() {
      _publishing = true;
      _errorMessage = null;
    });

    try {
      final saved = await ref
          .read(landlordListingsServiceProvider)
          .saveListing(session: session!, draft: draft, publish: true);
      final storage = ref.read(listingPhotoStorageProvider);
      for (final deletedUrl in draft.pendingDeletedPhotoUrls) {
        try {
          await storage.deletePhoto(session: session, pathOrUrl: deletedUrl);
        } catch (_) {
          // Best-effort cleanup after the listing row is already saved.
        }
      }
      ref.invalidate(myLandlordListingsProvider);
      ref.invalidate(landlordContactPhoneProvider);
      ref.invalidate(loadListingsProvider);
      ref.invalidate(loadListingByIdProvider(saved.id));
      ref.read(listingDraftProvider.notifier).clear();
      if (!mounted) {
        return;
      }
      setState(() => _publishedListing = saved);
    } on LandlordListingsException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Could not publish the listing. Check your connection and try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _publishing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final draft = ref.watch(listingDraftProvider);
    final published = _publishedListing;

    if (published != null) {
      return Card(
        key: const Key('preview_publish_confirmation'),
        color: colors.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.check_circle_outline, color: colors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Listing published!',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Your room is now live for students to view.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('view_published_listing_button'),
                onPressed: () => context.goNamed(
                  'listing-details',
                  pathParameters: {'id': published.id},
                ),
                icon: const Icon(Icons.open_in_new),
                label: const Text('View listing details'),
              ),
            ],
          ),
        ),
      );
    }

    final urls = draft.uploadedPhotoUrls;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Uploaded photos', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        if (urls.isEmpty)
          Text('No photos uploaded.', style: theme.textTheme.bodyLarge)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < urls.length; i++)
                ClipRRect(
                  key: Key('preview_uploaded_photo_$i'),
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 88,
                    height: 88,
                    child: ListingPhotoImage(photoUrl: urls[i]),
                  ),
                ),
            ],
          ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            key: const Key('preview_publish_error'),
            style: TextStyle(color: colors.error),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('preview_publish_button'),
          onPressed: _publishing ? null : _publish,
          child: _publishing
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(draft.isEditing ? 'Save & publish' : 'Publish listing'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _publishing
              ? null
              : () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.goNamed('draft-photos');
                  }
                },
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Back to photos'),
        ),
      ],
    );
  }
}

ListingAudience _sharedAudience(ListingFormAudience audience) =>
    switch (audience) {
      ListingFormAudience.studentsWelcome => ListingAudience.studentsWelcome,
      ListingFormAudience.girls => ListingAudience.girls,
      ListingFormAudience.boys => ListingAudience.boys,
    };

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
