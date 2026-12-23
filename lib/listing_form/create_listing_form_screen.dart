import 'dart:async';

import 'package:flutter/material.dart';

import '../ai/listing_photo_classifier.dart';
import 'listing_form_data.dart';
import 'listing_form_validators.dart';
import 'listing_photo_picker.dart';
import 'listing_photo_strip.dart';
import 'rent_parser.dart';

class CreateListingFormScreen extends StatefulWidget {
  const CreateListingFormScreen({
    super.key,
    this.onSubmitted,
    this.photoPicker,
    this.photoClassifier,
    this.initialData,
  });

  final ValueChanged<ListingFormData>? onSubmitted;
  final ListingPhotoPicker? photoPicker;
  final ListingPhotoClassifier? photoClassifier;
  final ListingFormData? initialData;

  @override
  State<CreateListingFormScreen> createState() =>
      _CreateListingFormScreenState();
}

class _CreateListingFormScreenState extends State<CreateListingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _addressController = TextEditingController();
  final _districtController = TextEditingController();
  final _roomsController = TextEditingController();
  final _rentController = TextEditingController();
  final _descriptionController = TextEditingController();
  final List<ListingPhoto> _photos = [];
  late final ListingPhotoPicker _photoPicker =
      widget.photoPicker ?? GalleryListingPhotoPicker();
  late final ListingPhotoClassifier _photoClassifier =
      widget.photoClassifier ?? TeachableListingPhotoClassifier();
  Future<void>? _classifierLoad;
  bool _classifierLoaded = false;
  bool _checkingPhotos = false;
  String? _propertyType;
  ListingFormAudience _audience = ListingFormAudience.studentsWelcome;

  Future<void> _loadClassifier() async {
    try {
      await _photoClassifier.load();
      if (mounted) {
        setState(() => _classifierLoaded = true);
      }
    } catch (error, stackTrace) {
      debugPrint('Listing photo classifier failed to load: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        setState(() => _classifierLoaded = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initialData;
    if (initial != null) {
      _titleController.text = initial.title;
      _addressController.text = initial.address;
      _districtController.text = initial.district;
      _roomsController.text = '${initial.roomCount}';
      if (initial.monthlyRentUzs > 0) {
        _rentController.text = '${initial.monthlyRentUzs}';
      }
      _descriptionController.text = initial.description;
      _photos.addAll(initial.photos);
      _propertyType = listingPropertyTypes.contains(initial.propertyType)
          ? initial.propertyType
          : null;
      _audience = initial.audience;
    }
  }

  @override
  void dispose() {
    unawaited(_photoClassifier.close());
    _titleController.dispose();
    _addressController.dispose();
    _districtController.dispose();
    _roomsController.dispose();
    _rentController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final remaining = maxListingPhotos - _photos.length;
    if (remaining <= 0) {
      return;
    }

    final List<ListingPhoto> picked;
    try {
      picked = await _photoPicker.pickPhotos(limit: remaining);
    } catch (error, stackTrace) {
      debugPrint('Listing photo picker failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the photo picker.')),
      );
      return;
    }
    if (!mounted || picked.isEmpty) {
      return;
    }

    setState(() => _photos.addAll(picked.take(remaining)));
    await _checkPickedPhotos(picked.take(remaining).toList(growable: false));
    if (!mounted) {
      return;
    }
    if (picked.length > remaining) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only $maxListingPhotos photos can be added.'),
        ),
      );
    }
  }

  Future<void> _checkPickedPhotos(List<ListingPhoto> photos) async {
    if (photos.isEmpty) {
      return;
    }

    setState(() => _checkingPhotos = true);
    try {
      await (_classifierLoad ??= _loadClassifier());
      if (!mounted) {
        return;
      }
      if (!_classifierLoaded) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Photo checking is unavailable. You can still continue.',
            ),
          ),
        );
        return;
      }

      for (final photo in photos) {
        var candidate = photo;
        while (true) {
          if (!_photos.contains(candidate)) {
            break;
          }
          final ListingPhotoPrediction prediction;
          try {
            prediction = await _photoClassifier.classify(candidate.bytes);
          } catch (error, stackTrace) {
            debugPrint('Listing photo classification failed: $error');
            debugPrintStack(stackTrace: stackTrace);
            if (!mounted) {
              return;
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Could not check "${candidate.name}". You can still continue.',
                ),
              ),
            );
            break;
          }
          if (!mounted) {
            return;
          }
          if (prediction.label != 'unrelated') {
            break;
          }

          final action = await showDialog<_PhotoWarningAction>(
            context: context,
            builder: (dialogContext) => Dialog(
              key: const Key('listing_photo_warning'),
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Theme.of(dialogContext).colorScheme.tertiary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Check this photo',
                              style: Theme.of(dialogContext)
                                  .textTheme
                                  .titleLarge,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: ColoredBox(
                          color: Theme.of(dialogContext)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: SizedBox(
                            height: 176,
                            child: Image.memory(
                              candidate.bytes,
                              key: const Key('warning_photo_preview'),
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Center(
                                    child: Icon(
                                      Icons.image_not_supported_outlined,
                                    ),
                                  ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'This image may not show an apartment or room.',
                        style: Theme.of(dialogContext).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('continue_with_photo'),
                        onPressed: () =>
                            Navigator.of(dialogContext)
                                .pop(_PhotoWarningAction.keep),
                        child: const Text('Keep photo'),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton.icon(
                            key: const Key('replace_flagged_photo'),
                            onPressed: () =>
                                Navigator.of(dialogContext)
                                    .pop(_PhotoWarningAction.replace),
                            icon: const Icon(Icons.swap_horiz),
                            label: const Text('Replace'),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            key: const Key('remove_flagged_photo'),
                            onPressed: () =>
                                Navigator.of(dialogContext)
                                    .pop(_PhotoWarningAction.remove),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Remove'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          if (!mounted) {
            return;
          }
          if (action == _PhotoWarningAction.remove) {
            _removePhotoByObject(candidate);
            break;
          }
          if (action == _PhotoWarningAction.replace) {
            final replacement = await _replacePhoto(candidate);
            if (!mounted || replacement == null) {
              break;
            }
            candidate = replacement;
            continue;
          }
          break;
        }
      }
    } finally {
      if (mounted) {
        setState(() => _checkingPhotos = false);
      }
    }
  }

  Future<ListingPhoto?> _replacePhoto(ListingPhoto photo) async {
    if (!_photos.contains(photo)) {
      return null;
    }

    final List<ListingPhoto> replacements;
    try {
      replacements = await _photoPicker.pickPhotos(limit: 1);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the photo picker.')),
        );
      }
      return null;
    }
    if (!mounted || replacements.isEmpty) {
      return null;
    }

    final replacement = replacements.first;
    final currentIndex = _photos.indexOf(photo);
    if (currentIndex < 0) {
      return null;
    }
    setState(() => _photos[currentIndex] = replacement);
    return replacement;
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
  }

  void _removePhotoByObject(ListingPhoto photo) {
    final index = _photos.indexOf(photo);
    if (index >= 0) {
      _removePhoto(index);
    }
  }

  void _handleSubmit() {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    final rent = parseRentUzs(_rentController.text);
    final roomCount = int.tryParse(_roomsController.text.trim());
    final propertyType = _propertyType;
    if (rent == null || roomCount == null || propertyType == null) {
      return;
    }

    final result = ListingFormData(
      title: _titleController.text.trim(),
      district: _districtController.text.trim(),
      address: _addressController.text.trim(),
      propertyType: propertyType,
      roomCount: roomCount,
      monthlyRentUzs: rent,
      audience: _audience,
      description: _descriptionController.text.trim(),
      photos: List.unmodifiable(_photos),
    );

    final onSubmitted = widget.onSubmitted;
    if (onSubmitted != null) {
      onSubmitted(result);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Room at "${result.address}" is ready to submit.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post a room')),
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
                  key: const Key('listing_title_field'),
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Listing title',
                    hintText: 'e.g. Bright room near the metro',
                  ),
                  validator: ListingFormValidators.validateTitle,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('listing_address_field'),
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    hintText: 'e.g. St. Movarounnahr, 24, Mirzo Ulugbek',
                  ),
                  validator: ListingFormValidators.validateAddress,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('listing_district_field'),
                  controller: _districtController,
                  decoration: const InputDecoration(
                    labelText: 'District',
                    hintText: 'e.g. Chilonzor',
                  ),
                  validator: ListingFormValidators.validateDistrict,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: const Key('listing_property_type_field'),
                  initialValue: _propertyType,
                  decoration: const InputDecoration(labelText: 'Property type'),
                  items: [
                    for (final type in listingPropertyTypes)
                      DropdownMenuItem(value: type, child: Text(type)),
                  ],
                  validator: ListingFormValidators.validatePropertyType,
                  onChanged: (value) => setState(() => _propertyType = value),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('listing_rooms_field'),
                  controller: _roomsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Number of rooms',
                    hintText: 'e.g. 2',
                  ),
                  validator: ListingFormValidators.validateRoomCount,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('listing_rent_field'),
                  controller: _rentController,
                  keyboardType: TextInputType.text,
                  decoration: const InputDecoration(
                    labelText: 'Rent for the whole apartment (UZS / month)',
                    hintText: 'e.g. 3.5M or 3500000',
                  ),
                  validator: ListingFormValidators.validateMonthlyRent,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<ListingFormAudience>(
                  key: const Key('listing_audience_field'),
                  initialValue: _audience,
                  decoration: const InputDecoration(
                    labelText: 'Who is it for?',
                  ),
                  items: [
                    for (final audience in ListingFormAudience.values)
                      DropdownMenuItem(
                        value: audience,
                        child: Text(audience.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _audience = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('listing_description_field'),
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Short description',
                    hintText: 'e.g. 2 rooms, 2 students, 1.75M each',
                  ),
                  validator: ListingFormValidators.validateDescription,
                ),
                const SizedBox(height: 16),
                Text(
                  'Photos (${_photos.length}/$maxListingPhotos)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('add_photos_button'),
                  onPressed:
                      _photos.length >= maxListingPhotos || _checkingPhotos
                      ? null
                      : _addPhotos,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    _checkingPhotos ? 'Checking photos...' : 'Add photos',
                  ),
                ),
                if (_photos.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ListingPhotoStrip(photos: _photos, onRemove: _removePhoto),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  key: const Key('submit_listing_button'),
                  onPressed: _handleSubmit,
                  child: const Text('Submit room'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _PhotoWarningAction { keep, remove, replace }
