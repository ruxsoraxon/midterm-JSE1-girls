import '../models/listing.dart';

/// The fields a student can edit on a saved search. The campus is kept by its
/// ID, so it follows the shared campus catalog instead of copying it.
class SavedSearchInput {
  const SavedSearchInput({
    required this.name,
    this.query = '',
    this.maxMonthlyRentUzs,
    this.audience,
    this.campusId,
  });

  /// The limits of the `saved_searches` table. Change them together with the
  /// checks in the migration.
  static const int maxNameLength = 60;
  static const int maxQueryLength = 200;

  /// Whether [text] fits the way Postgres `length()` counts: in code points. A
  /// text field counts an emoji as one character, but it can be several here.
  static bool fits(String text, int maxLength) =>
      text.runes.length <= maxLength;

  final String name;
  final String query;

  /// Maximum rent in UZS, or null for no limit.
  final int? maxMonthlyRentUzs;

  /// One audience category, or null for all categories.
  final ListingAudience? audience;

  /// The campus the distances are measured from, or null for none.
  final String? campusId;
}

/// A search the student saved: the Explore text query, rent and audience
/// filters, and the campus.
class SavedSearch extends SavedSearchInput {
  const SavedSearch({
    required this.id,
    required this.createdAt,
    required super.name,
    super.query,
    super.maxMonthlyRentUzs,
    super.audience,
    super.campusId,
  });

  factory SavedSearch.fromInput(
    String id,
    SavedSearchInput input, {
    required DateTime createdAt,
  }) => SavedSearch(
    id: id,
    createdAt: createdAt,
    name: input.name,
    query: input.query,
    maxMonthlyRentUzs: input.maxMonthlyRentUzs,
    audience: input.audience,
    campusId: input.campusId,
  );

  final String id;
  final DateTime createdAt;

  /// The row shape used by both the Supabase table and the local store.
  factory SavedSearch.fromMap(Map<String, dynamic> map) => SavedSearch(
    id: map['id'] as String,
    createdAt: DateTime.parse(map['created_at'] as String),
    name: map['name'] as String,
    query: (map['query_text'] as String?) ?? '',
    maxMonthlyRentUzs: (map['max_monthly_rent_uzs'] as num?)?.toInt(),
    audience: _audienceFromDb(map['audience'] as String?),
    campusId: map['campus_id'] as String?,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'created_at': createdAt.toIso8601String(),
    ...inputToMap(this),
  };

  /// The editable columns only. This is what is sent when creating or
  /// updating a row; the server sets the ID, the owner and the times.
  static Map<String, dynamic> inputToMap(SavedSearchInput input) => {
    'name': input.name,
    'query_text': input.query,
    'max_monthly_rent_uzs': input.maxMonthlyRentUzs,
    'audience': _audienceToDb(input.audience),
    'campus_id': input.campusId,
  };
}

String? _audienceToDb(ListingAudience? audience) => switch (audience) {
  null => null,
  ListingAudience.studentsWelcome => 'students_welcome',
  ListingAudience.girls => 'girls',
  ListingAudience.boys => 'boys',
};

ListingAudience? _audienceFromDb(String? value) =>
    value == null ? null : ListingAudience.fromString(value);
