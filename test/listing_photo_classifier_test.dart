import 'package:flutter_test/flutter_test.dart';
import 'package:real_landlords_for_students/ai/listing_photo_classifier.dart';

void main() {
  test('parses Teachable Machine labels', () {
    expect(parseListingPhotoLabels('0 apartment\n1 unrelated\n'), [
      'apartment',
      'unrelated',
    ]);
  });

  test('parses labels containing spaces and Windows line endings', () {
    expect(
      parseListingPhotoLabels('0 apartment photo\r\n1 not apartment\r\n'),
      ['apartment photo', 'not apartment'],
    );
  });
}
