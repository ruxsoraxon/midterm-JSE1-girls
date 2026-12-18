import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import 'landlord_listing_validators.dart';
import 'landlord_only_screen.dart';
import 'listing_draft.dart';

class LocationScreen extends ConsumerStatefulWidget {
  const LocationScreen({super.key});

  @override
  ConsumerState<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends ConsumerState<LocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final draft = ref.read(listingDraftProvider);
    _addressController.text = draft.address;
    _latitudeController.text = draft.latitude?.toString() ?? '';
    _longitudeController.text = draft.longitude?.toString() ?? '';
  }

  @override
  void dispose() {
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  void _saveDraft() {
    ref
        .read(listingDraftProvider.notifier)
        .updateLocation(
          address: _addressController.text,
          latitude: double.tryParse(_latitudeController.text.trim()),
          longitude: double.tryParse(_longitudeController.text.trim()),
        );
  }

  void _continue() {
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    _saveDraft();
    context.pushNamed('draft-rent');
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    if (session == null || session.role != UserRole.landlord) {
      return const LandlordOnlyScreen(title: 'Room location');
    }

    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Room location')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Where is the room?', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  'Find your building on a map, press and hold it, and copy '
                  'the two numbers. Only Tashkent is supported.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('location_address_field'),
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Street address',
                    hintText: 'e.g. St. Movarounnahr, 24',
                  ),
                  validator: LandlordListingValidators.validateAddress,
                  onChanged: (_) => _saveDraft(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('location_latitude_field'),
                  controller: _latitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Latitude',
                    hintText: 'e.g. 41.3407',
                  ),
                  validator: LandlordListingValidators.validateLatitude,
                  onChanged: (_) => _saveDraft(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('location_longitude_field'),
                  controller: _longitudeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Longitude',
                    hintText: 'e.g. 69.2878',
                  ),
                  validator: LandlordListingValidators.validateLongitude,
                  onChanged: (_) => _saveDraft(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('location_continue_button'),
                  onPressed: _continue,
                  child: const Text('Continue'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
