const List<String> listingPropertyTypes = [
  'Apartment',
  'Private Room',
  'Shared Room',
];

enum ListingFormAudience {
  studentsWelcome('Students welcome'),
  girls('Girls'),
  boys('Boys');

  const ListingFormAudience(this.label);

  final String label;
}

class ListingFormData {
  const ListingFormData({
    required this.title,
    required this.district,
    required this.address,
    required this.propertyType,
    required this.roomCount,
    required this.monthlyRentUzs,
    required this.audience,
    required this.description,
  });

  final String title;
  final String district;
  final String address;
  final String propertyType;
  final int roomCount;
  final int monthlyRentUzs;
  final ListingFormAudience audience;
  final String description;
}
