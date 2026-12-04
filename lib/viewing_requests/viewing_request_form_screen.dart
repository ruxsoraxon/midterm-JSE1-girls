import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/listing_repository.dart';
import '../models/listing.dart';
import 'viewing_request_providers.dart';
import 'viewing_request_validators.dart';

class ViewingRequestFormScreen extends ConsumerStatefulWidget {
  const ViewingRequestFormScreen({super.key, required this.listingId});

  final String listingId;

  @override
  ConsumerState<ViewingRequestFormScreen> createState() =>
      _ViewingRequestFormScreenState();
}

class _ViewingRequestFormScreenState
    extends ConsumerState<ViewingRequestFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _timeController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  void _handleSubmit(Listing listing) {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    ref
        .read(viewingRequestsProvider.notifier)
        .add(
          listingId: listing.id,
          landlordId: listing.landlordId,
          studentName: _nameController.text,
          phone: _phoneController.text,
          preferredTime: _timeController.text,
        );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Viewing request sent for "${listing.title}".')),
    );
    context.pushReplacementNamed('viewing-requests');
  }

  @override
  Widget build(BuildContext context) {
    final listing = ref
        .watch(listingRepositoryProvider)
        .getListingById(widget.listingId);

    if (listing == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Request a viewing')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'This listing could not be found.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Request a viewing')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(listing.title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '${listing.district} · ${listing.address}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  key: const Key('viewing_name_field'),
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Your name'),
                  validator: ViewingRequestValidators.validateName,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('viewing_phone_field'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    hintText: 'e.g. +998 90 123 45 67',
                  ),
                  validator: ViewingRequestValidators.validatePhone,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('viewing_time_field'),
                  controller: _timeController,
                  decoration: const InputDecoration(
                    labelText: 'Preferred time',
                    hintText: 'e.g. Saturday after 3 pm',
                  ),
                  validator: ViewingRequestValidators.validatePreferredTime,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  key: const Key('submit_viewing_button'),
                  onPressed: () => _handleSubmit(listing),
                  child: const Text('Send request'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
