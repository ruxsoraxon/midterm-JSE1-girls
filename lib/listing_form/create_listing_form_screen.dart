import 'package:flutter/material.dart';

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
    this.initialData,
  });

  final ValueChanged<ListingFormData>? onSubmitted;
  final ListingPhotoPicker? photoPicker;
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
  String? _propertyType;
  ListingFormAudience _audience = ListingFormAudience.studentsWelcome;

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
    } catch (_) {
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
    if (picked.length > remaining) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only $maxListingPhotos photos can be added.'),
        ),
      );
    }
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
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
                  onPressed: _photos.length >= maxListingPhotos
                      ? null
                      : _addPhotos,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Add photos'),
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
