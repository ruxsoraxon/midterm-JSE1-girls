class ViewingRequest {
  const ViewingRequest({
    required this.id,
    required this.listingId,
    required this.landlordId,
    required this.studentName,
    required this.phone,
    required this.preferredTime,
    required this.createdAt,
  });

  final String id;
  final String listingId;
  final String landlordId;
  final String studentName;
  final String phone;
  final String preferredTime;
  final DateTime createdAt;
}
