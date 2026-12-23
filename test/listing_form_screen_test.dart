import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:real_landlords_for_students/ai/listing_photo_classifier.dart';
import 'package:real_landlords_for_students/listing_form/create_listing_form_screen.dart';
import 'package:real_landlords_for_students/listing_form/listing_form_data.dart';
import 'package:real_landlords_for_students/listing_form/listing_photo_picker.dart';
import 'package:real_landlords_for_students/listing_form/listing_preview_screen.dart';

Future<void> _pumpForm(
  WidgetTester tester, {
  ValueChanged<ListingFormData>? onSubmitted,
  ListingPhotoPicker? photoPicker,
  ListingPhotoClassifier? photoClassifier,
}) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: CreateListingFormScreen(
        onSubmitted: onSubmitted,
        photoPicker: photoPicker,
        photoClassifier:
            photoClassifier ??
            _FakeListingPhotoClassifier(const [
              ListingPhotoPrediction(label: 'apartment', confidence: 0.9),
            ]),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

ListingPhoto _photo(int index) =>
    ListingPhoto(name: 'room_$index.png', bytes: _pngBytes);

class _FakePhotoPicker implements ListingPhotoPicker {
  _FakePhotoPicker(this.batches);

  final List<List<ListingPhoto>> batches;
  final List<int> limits = [];
  var _calls = 0;

  @override
  Future<List<ListingPhoto>> pickPhotos({required int limit}) async {
    limits.add(limit);
    if (_calls >= batches.length) {
      return const [];
    }
    return batches[_calls++];
  }
}

class _FakeListingPhotoClassifier implements ListingPhotoClassifier {
  _FakeListingPhotoClassifier(this.predictions, {this.loadCompleter});

  final List<ListingPhotoPrediction> predictions;
  final Completer<void>? loadCompleter;
  bool loaded = false;
  bool closed = false;
  var _classifyCalls = 0;

  @override
  Future<void> load() {
    loaded = true;
    return loadCompleter?.future ?? Future<void>.value();
  }

  @override
  Future<ListingPhotoPrediction> classify(Uint8List bytes) async {
    final index = _classifyCalls++;
    return predictions[index < predictions.length
        ? index
        : predictions.length - 1];
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

class _FailingListingPhotoClassifier implements ListingPhotoClassifier {
  @override
  Future<void> load() async {}

  @override
  Future<ListingPhotoPrediction> classify(Uint8List bytes) async {
    throw FormatException('Not a readable image');
  }

  @override
  Future<void> close() async {}
}

Future<void> _tapAddPhotos(WidgetTester tester) async {
  final button = find.byKey(const Key('add_photos_button'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _enterField(WidgetTester tester, String key, String text) async {
  final field = find.byKey(Key(key));
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
}

Future<void> _chooseOption(
  WidgetTester tester,
  String key,
  String label,
) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _fillCoreDetails(WidgetTester tester) async {
  await _enterField(
    tester,
    'listing_title_field',
    'Bright room near Chilonzor',
  );
  await _enterField(tester, 'listing_district_field', 'Chilonzor');
  await _enterField(tester, 'listing_rooms_field', '2');
  await _chooseOption(tester, 'listing_property_type_field', 'Apartment');
}

Future<void> _tapSubmit(WidgetTester tester) async {
  final submitButton = find.byKey(const Key('submit_listing_button'));
  await tester.ensureVisible(submitButton);
  await tester.tap(submitButton);
  await tester.pump();
}

void main() {
  testWidgets('Shows required errors when submitted empty', (tester) async {
    ListingFormData? submitted;

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _tapSubmit(tester);

    expect(submitted, isNull);
    expect(find.text('Title is required.'), findsOneWidget);
    expect(find.text('Address is required.'), findsOneWidget);
    expect(find.text('District is required.'), findsOneWidget);
    expect(find.text('Choose a property type.'), findsOneWidget);
    expect(find.text('Number of rooms is required.'), findsOneWidget);
    expect(find.text('Monthly rent is required.'), findsOneWidget);
    expect(find.text('Description is required.'), findsOneWidget);
  });

  testWidgets('Rejects text and negative numbers as rent', (tester) async {
    ListingFormData? submitted;

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '-100');
    await _enterField(
      tester,
      'listing_description_field',
      '2 rooms, 2 students, 1.75M each',
    );

    await _tapSubmit(tester);

    expect(submitted, isNull);
    expect(
      find.text('Enter the rent in UZS: digits (3500000) or millions (3.5M).'),
      findsOneWidget,
    );
  });

  testWidgets('Rejects a room count outside 1 to 10', (tester) async {
    ListingFormData? submitted;

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_rooms_field', '11');
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3500000');
    await _enterField(
      tester,
      'listing_description_field',
      '2 rooms, 2 students, 1.75M each',
    );

    await _tapSubmit(tester);

    expect(submitted, isNull);
    expect(
      find.text('Enter a number of rooms between 1 and 10.'),
      findsOneWidget,
    );
  });

  testWidgets('Submits every field with the default audience', (tester) async {
    ListingFormData? submitted;

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3.5M');
    await _enterField(
      tester,
      'listing_description_field',
      '2 rooms, 2 students, 1.75M each',
    );

    await _tapSubmit(tester);

    expect(submitted, isNotNull);
    expect(submitted!.title, 'Bright room near Chilonzor');
    expect(submitted!.district, 'Chilonzor');
    expect(submitted!.address, 'St. Movarounnahr, 24');
    expect(submitted!.propertyType, 'Apartment');
    expect(submitted!.roomCount, 2);
    expect(submitted!.monthlyRentUzs, 3500000);
    expect(submitted!.audience, ListingFormAudience.studentsWelcome);
    expect(submitted!.description, '2 rooms, 2 students, 1.75M each');
    expect(
      find.text('Room at "St. Movarounnahr, 24" is ready to submit.'),
      findsNothing,
    );
  });

  testWidgets('Submits the audience chosen in the dropdown', (tester) async {
    ListingFormData? submitted;

    await _pumpForm(tester, onSubmitted: (data) => submitted = data);
    await _fillCoreDetails(tester);
    await _enterField(
      tester,
      'listing_address_field',
      'St. Abdulla Kadiri, 31',
    );
    await _enterField(tester, 'listing_rent_field', '2800000');
    await _enterField(
      tester,
      'listing_description_field',
      'Quiet room for one student near the metro.',
    );
    await _chooseOption(tester, 'listing_audience_field', 'Girls');

    await _tapSubmit(tester);

    expect(submitted, isNotNull);
    expect(submitted!.monthlyRentUzs, 2800000);
    expect(submitted!.audience, ListingFormAudience.girls);
  });
  testWidgets('Shows a snackbar when no callback is provided', (tester) async {
    await _pumpForm(tester);
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3500000');
    await _enterField(
      tester,
      'listing_description_field',
      'Quiet apartment near the university.',
    );

    await _tapSubmit(tester);

    expect(
      find.text('Room at "St. Movarounnahr, 24" is ready to submit.'),
      findsOneWidget,
    );
  });
  testWidgets('Adds selected photos and shows their previews', (tester) async {
    final picker = _FakePhotoPicker([
      [_photo(0), _photo(1), _photo(2)],
    ]);

    await _pumpForm(tester, photoPicker: picker);
    await _tapAddPhotos(tester);

    expect(find.text('Photos (3/5)'), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_0')), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_1')), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_2')), findsOneWidget);
    expect(find.byKey(const Key('listing_photo_warning')), findsNothing);
  });

  testWidgets('Removes a selected photo', (tester) async {
    final picker = _FakePhotoPicker([
      [_photo(0), _photo(1), _photo(2)],
    ]);

    await _pumpForm(tester, photoPicker: picker);
    await _tapAddPhotos(tester);

    final remove = find.byKey(const Key('remove_photo_1'));
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();

    expect(find.text('Photos (2/5)'), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_1')), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_2')), findsNothing);
  });

  testWidgets('Warns about an unrelated photo but allows continuing', (
    tester,
  ) async {
    final picker = _FakePhotoPicker([
      [_photo(0)],
    ]);
    final classifier = _FakeListingPhotoClassifier(const [
      ListingPhotoPrediction(label: 'unrelated', confidence: 0.9),
    ]);
    ListingFormData? submitted;

    await _pumpForm(
      tester,
      photoPicker: picker,
      photoClassifier: classifier,
      onSubmitted: (data) => submitted = data,
    );
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3500000');
    await _enterField(
      tester,
      'listing_description_field',
      'Quiet apartment near the university.',
    );
    await _tapAddPhotos(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('listing_photo_warning')), findsOneWidget);
    expect(find.text('Check this photo'), findsOneWidget);
    expect(find.byKey(const Key('warning_photo_preview')), findsOneWidget);

    await tester.tap(find.byKey(const Key('continue_with_photo')));
    await tester.pumpAndSettle();
    await _tapSubmit(tester);

    expect(submitted, isNotNull);
  });

  testWidgets('Can remove a photo from its warning', (tester) async {
    final picker = _FakePhotoPicker([
      [_photo(0)],
    ]);
    final classifier = _FakeListingPhotoClassifier(const [
      ListingPhotoPrediction(label: 'unrelated', confidence: 0.9),
    ]);

    await _pumpForm(tester, photoPicker: picker, photoClassifier: classifier);
    await _tapAddPhotos(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('remove_flagged_photo')));
    await tester.pumpAndSettle();

    expect(find.text('Photos (0/5)'), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_0')), findsNothing);
  });

  testWidgets('Can replace a flagged photo with a likely apartment photo', (
    tester,
  ) async {
    final picker = _FakePhotoPicker([
      [_photo(0)],
      [_photo(1)],
    ]);
    final classifier = _FakeListingPhotoClassifier(const [
      ListingPhotoPrediction(label: 'unrelated', confidence: 0.9),
      ListingPhotoPrediction(label: 'apartment', confidence: 0.8),
    ]);

    await _pumpForm(tester, photoPicker: picker, photoClassifier: classifier);
    await _tapAddPhotos(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('replace_flagged_photo')));
    await tester.pumpAndSettle();

    expect(find.text('Photos (1/5)'), findsOneWidget);
    expect(classifier._classifyCalls, 2);
    expect(find.byKey(const Key('listing_photo_warning')), findsNothing);
  });

  testWidgets('Waits for the model when photos are picked during loading', (
    tester,
  ) async {
    final loadCompleter = Completer<void>();
    final classifier = _FakeListingPhotoClassifier(const [
      ListingPhotoPrediction(label: 'unrelated', confidence: 0.9),
    ], loadCompleter: loadCompleter);
    final picker = _FakePhotoPicker([
      [_photo(0)],
    ]);

    await _pumpForm(tester, photoPicker: picker, photoClassifier: classifier);
    await _tapAddPhotos(tester);
    expect(find.byKey(const Key('listing_photo_warning')), findsNothing);

    loadCompleter.complete();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('listing_photo_warning')), findsOneWidget);
  });

  testWidgets('Photo-check failure does not block submission', (tester) async {
    final picker = _FakePhotoPicker([
      [_photo(0)],
    ]);
    ListingFormData? submitted;

    await _pumpForm(
      tester,
      photoPicker: picker,
      photoClassifier: _FailingListingPhotoClassifier(),
      onSubmitted: (data) => submitted = data,
    );
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3500000');
    await _enterField(
      tester,
      'listing_description_field',
      'Quiet apartment near the university.',
    );
    await _tapAddPhotos(tester);
    await tester.pumpAndSettle();

    expect(
      find.text('Could not check "room_0.png". You can still continue.'),
      findsOneWidget,
    );

    await _tapSubmit(tester);
    expect(submitted, isNotNull);
  });

  testWidgets('Keeps at most five photos', (tester) async {
    final picker = _FakePhotoPicker([
      [for (var i = 0; i < 7; i++) _photo(i)],
    ]);

    await _pumpForm(tester, photoPicker: picker);
    await _tapAddPhotos(tester);

    expect(find.text('Photos (5/5)'), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_4')), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_5')), findsNothing);
    expect(find.text('Only 5 photos can be added.'), findsOneWidget);

    final button = tester.widget<OutlinedButton>(
      find.byKey(const Key('add_photos_button')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('Submits the selected photos with the form data', (tester) async {
    ListingFormData? submitted;
    final picker = _FakePhotoPicker([
      [_photo(0), _photo(1)],
    ]);

    await _pumpForm(
      tester,
      onSubmitted: (data) => submitted = data,
      photoPicker: picker,
    );
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3500000');
    await _enterField(
      tester,
      'listing_description_field',
      'Quiet apartment near the university.',
    );
    await _tapAddPhotos(tester);

    await _tapSubmit(tester);

    expect(submitted, isNotNull);
    expect(submitted!.photos.map((photo) => photo.name), [
      'room_0.png',
      'room_1.png',
    ]);
  });

  testWidgets('Keeps the photos when returning from the preview', (
    tester,
  ) async {
    final picker = _FakePhotoPicker([
      [_photo(0), _photo(1)],
    ]);
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => CreateListingFormScreen(
            photoPicker: picker,
            onSubmitted: (data) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ListingPreviewScreen(data: data),
              ),
            ),
          ),
        ),
      ),
    );
    await _fillCoreDetails(tester);
    await _enterField(tester, 'listing_address_field', 'St. Movarounnahr, 24');
    await _enterField(tester, 'listing_rent_field', '3500000');
    await _enterField(
      tester,
      'listing_description_field',
      'Quiet apartment near the university.',
    );
    await _tapAddPhotos(tester);

    await _tapSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.text('Preview room'), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_1')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Post a room'), findsOneWidget);
    expect(find.text('Photos (2/5)'), findsOneWidget);
    expect(find.byKey(const Key('photo_thumb_1')), findsOneWidget);
  });
  testWidgets('Asks the picker only for the remaining photo slots', (
    tester,
  ) async {
    final picker = _FakePhotoPicker([
      [_photo(0), _photo(1), _photo(2)],
      [_photo(3)],
    ]);

    await _pumpForm(tester, photoPicker: picker);
    await _tapAddPhotos(tester);
    expect(picker.limits, [5]);

    await _tapAddPhotos(tester);
    expect(picker.limits, [5, 2]);
  });
}
