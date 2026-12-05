import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../formatters.dart';
import '../models/listing.dart';
import 'listing_form_data.dart';
import 'listing_photo_strip.dart';

class ListingPreviewScreen extends StatelessWidget {
  const ListingPreviewScreen({super.key, this.data});

  final ListingFormData? data;

  @override
  Widget build(BuildContext context) {
    final formData = data;
    return Scaffold(
      appBar: AppBar(title: const Text('Preview room')),
      body: SafeArea(
        top: false,
        child: formData == null
            ? const _PreviewUnavailable()
            : _PreviewContent(data: formData),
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
  const _PreviewContent({required this.data});

  final ListingFormData data;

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
