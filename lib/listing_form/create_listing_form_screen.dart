import 'package:flutter/material.dart';

import 'listing_form_data.dart';
import 'listing_form_validators.dart';
import 'rent_parser.dart';

class CreateListingFormScreen extends StatefulWidget {
  const CreateListingFormScreen({super.key, this.onSubmitted});

  final ValueChanged<ListingFormData>? onSubmitted;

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
  String? _propertyType;
  ListingFormAudience _audience = ListingFormAudience.studentsWelcome;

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
