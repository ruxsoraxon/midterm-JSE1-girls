import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import '../data/listing_repository.dart';
import 'landlord_listing_validators.dart';
import 'landlord_listings_repository.dart';
import 'landlord_only_screen.dart';
import 'listing_draft.dart';
import 'listing_photo_storage.dart';

class RentAmenitiesScreen extends ConsumerStatefulWidget {
  const RentAmenitiesScreen({super.key});

  @override
  ConsumerState<RentAmenitiesScreen> createState() =>
      _RentAmenitiesScreenState();
}

class _RentAmenitiesScreenState extends ConsumerState<RentAmenitiesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _rentController = TextEditingController();
  final _phoneController = TextEditingController();
  final Set<String> _amenities = {};
  bool _isAvailable = true;
  bool _publishing = false;
  String? _amenitiesError;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(listingDraftProvider);
    _rentController.text = draft.monthlyRentUzs?.toString() ?? '';
    _phoneController.text = draft.contactPhone;
    _amenities.addAll(draft.amenities);
    _isAvailable = draft.isAvailable;
  }

  @override
  void dispose() {
    _rentController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  List<String> get _selectedAmenities =>
      standardListingAmenities.where(_amenities.contains).toList();

  void _saveDraft() {
    ref
        .read(listingDraftProvider.notifier)
        .updateRentAndAmenities(
          monthlyRentUzs: LandlordListingValidators.parseRentUzs(
            _rentController.text,
          ),
          amenities: _selectedAmenities,
          isAvailable: _isAvailable,
          contactPhone: _phoneController.text,
        );
  }

  Future<void> _publish() async {
    if (_publishing) {
      return;
    }
    final amenitiesError = LandlordListingValidators.validateAmenities(
      _selectedAmenities,
    );
    setState(() => _amenitiesError = amenitiesError);
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate() || amenitiesError != null) {
      return;
    }

    final session = ref.read(authSessionProvider);
    if (session == null) {
      setState(() => _errorMessage = 'Please sign in again.');
      return;
    }

    _saveDraft();
    final draft = ref.read(listingDraftProvider);
    if (draft.title.isEmpty || !draft.hasValidCoordinates) {
      setState(
        () => _errorMessage = 'Complete the room details and location first.',
      );
      return;
    }

    setState(() {
      _publishing = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(landlordListingsServiceProvider)
          .saveListing(session: session, draft: draft, publish: true);
      final storage = ref.read(listingPhotoStorageProvider);
      for (final deletedUrl in draft.pendingDeletedPhotoUrls) {
        try {
          await storage.deletePhoto(session: session, pathOrUrl: deletedUrl);
        } catch (_) {}
      }
      ref.read(listingDraftProvider.notifier).clear();
      ref.invalidate(myLandlordListingsProvider);
      ref.invalidate(landlordContactPhoneProvider);
      ref.invalidate(loadListingsProvider);
      if (!mounted) {
        return;
      }
      context.goNamed('my-listings');
    } on LandlordListingsException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(
        () => _errorMessage =
            'Could not reach the server. Check your connection and try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _publishing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    if (session == null || session.role != UserRole.landlord) {
      return const LandlordOnlyScreen(title: 'Rent and amenities');
    }

    final theme = Theme.of(context);
    final isEditing = ref.watch(
      listingDraftProvider.select((draft) => draft.isEditing),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Rent and amenities')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('rent_amount_field'),
                  controller: _rentController,
                  decoration: const InputDecoration(
                    labelText: 'Rent for the whole apartment (UZS / month)',
                    hintText: 'e.g. 3.5M or 3500000',
                  ),
                  validator: LandlordListingValidators.validateMonthlyRent,
                  onChanged: (_) => _saveDraft(),
                ),
                const SizedBox(height: 24),
                Text('Amenities', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final amenity in standardListingAmenities)
                      FilterChip(
                        key: Key('amenity_$amenity'),
                        label: Text(amenity),
                        selected: _amenities.contains(amenity),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _amenities.add(amenity);
                            } else {
                              _amenities.remove(amenity);
                            }
                            _amenitiesError = null;
                          });
                          _saveDraft();
                        },
                      ),
                  ],
                ),
                if (_amenitiesError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _amenitiesError!,
                    key: const Key('amenities_error_text'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                SwitchListTile(
                  key: const Key('rent_available_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Available now'),
                  subtitle: const Text(
                    'Students only see rooms that are marked available.',
                  ),
                  value: _isAvailable,
                  onChanged: (value) {
                    setState(() => _isAvailable = value);
                    _saveDraft();
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('rent_phone_field'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Contact phone',
                    hintText: 'e.g. +998 90 123 45 67',
                  ),
                  validator: LandlordListingValidators.validatePublishPhone,
                  onChanged: (_) => _saveDraft(),
                ),
                const SizedBox(height: 8),
                Text(
                  'Publishing shares this number with signed-in students '
                  'through the Contact Landlord flow. It is saved on your '
                  'profile and is not verified.',
                  key: const Key('rent_phone_disclosure'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage!,
                    key: const Key('rent_error_text'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  key: const Key('rent_manage_photos_button'),
                  onPressed: _publishing
                      ? null
                      : () {
                          final amenitiesError =
                              LandlordListingValidators.validateAmenities(
                                _selectedAmenities,
                              );
                          setState(() => _amenitiesError = amenitiesError);
                          final formState = _formKey.currentState;
                          if (formState == null ||
                              !formState.validate() ||
                              amenitiesError != null) {
                            return;
                          }
                          _saveDraft();
                          context.pushNamed('draft-photos');
                        },
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Manage photos & review'),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('rent_publish_button'),
                  onPressed: _publishing ? null : _publish,
                  child: _publishing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isEditing ? 'Save changes' : 'Publish listing'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
