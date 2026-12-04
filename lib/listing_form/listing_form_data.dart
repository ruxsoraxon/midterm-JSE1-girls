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
    required this.address,
    required this.monthlyRentUzs,
    required this.audience,
    required this.description,
  });

  final String address;
  final int monthlyRentUzs;
  final ListingFormAudience audience;
  final String description;
}
