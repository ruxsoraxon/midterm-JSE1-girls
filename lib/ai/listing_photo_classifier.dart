import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart';
import 'package:image/image.dart' as img;

import 'listing_photo_inference_factory.dart';

class ListingPhotoPrediction {
  const ListingPhotoPrediction({required this.label, required this.confidence});

  final String label;
  final double confidence;
}

abstract class ListingPhotoClassifier {
  Future<void> load();

  Future<ListingPhotoPrediction> classify(Uint8List bytes);

  Future<void> close();
}

List<String> parseListingPhotoLabels(String raw) => [
  for (final line in raw.split('\n'))
    if (line.trim().isNotEmpty)
      line.trim().replaceFirst(RegExp(r'^\d+\s+'), ''),
];

Float32List _prepareInputTensor(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Not a readable image');
  }

  final square = img.copyResizeCropSquare(
    img.bakeOrientation(decoded),
    size: TeachableListingPhotoClassifier.inputSize,
  );
  final input = Float32List(
    TeachableListingPhotoClassifier.inputSize *
        TeachableListingPhotoClassifier.inputSize *
        3,
  );
  var index = 0;
  for (var y = 0; y < TeachableListingPhotoClassifier.inputSize; y++) {
    for (var x = 0; x < TeachableListingPhotoClassifier.inputSize; x++) {
      final pixel = square.getPixel(x, y);
      input[index++] = pixel.r / 127.5 - 1;
      input[index++] = pixel.g / 127.5 - 1;
      input[index++] = pixel.b / 127.5 - 1;
    }
  }
  return input;
}

class TeachableListingPhotoClassifier implements ListingPhotoClassifier {
  static const inputSize = 224;
  static const modelAsset = 'assets/model/model_unquant.tflite';
  static const labelsAsset = 'assets/model/labels.txt';

  Interpreter? _interpreter;
  IsolateInterpreter? _inferenceRunner;
  List<String>? _labels;
  Future<void>? _loadFuture;
  bool _closed = false;

  @override
  Future<void> load() => _loadFuture ??= _load();

  Future<void> _load() async {
    if (_closed) {
      throw StateError('The photo classifier is closed.');
    }
    await initializeWeb();
    final interpreter = await Interpreter.fromAsset(modelAsset);
    IsolateInterpreter? runner;
    try {
      final labels = parseListingPhotoLabels(
        await rootBundle.loadString(labelsAsset),
      );
      final input = interpreter.getInputTensor(0);
      final output = interpreter.getOutputTensor(0);
      if (labels.isEmpty ||
          input.shape.join(',') != '1,$inputSize,$inputSize,3' ||
          input.type != TensorType.float32 ||
          output.shape.join(',') != '1,${labels.length}' ||
          output.type != TensorType.float32) {
        throw StateError('The photo model tensors do not match its labels.');
      }

      runner = await createPhotoInferenceRunner(interpreter);
      if (_closed) {
        await closePhotoInferenceRunner(runner, interpreter);
        return;
      }
      _interpreter = interpreter;
      _inferenceRunner = runner;
      _labels = labels;
    } catch (_) {
      if (runner != null) {
        await closePhotoInferenceRunner(runner, interpreter);
      } else {
        interpreter.close();
      }
      rethrow;
    }
  }

  @override
  Future<ListingPhotoPrediction> classify(Uint8List bytes) async {
    final runner = _inferenceRunner;
    final labels = _labels;
    if (runner == null || labels == null || _closed) {
      throw StateError('The photo classifier is not loaded.');
    }

    final input = await compute(_prepareInputTensor, bytes);
    final output = Float32List(labels.length);
    if (kIsWeb) {
      final webOutput = [List<double>.filled(labels.length, 0)];
      await runner.run(input, webOutput);
      output.setAll(0, webOutput.single);
    } else {
      await runner.run(input, output);
    }

    var topIndex = 0;
    for (var i = 0; i < labels.length; i++) {
      final confidence = output[i];
      if (!confidence.isFinite || confidence < 0 || confidence > 1) {
        throw StateError('The photo model returned invalid confidence values.');
      }
      if (confidence > output[topIndex]) {
        topIndex = i;
      }
    }
    return ListingPhotoPrediction(
      label: labels[topIndex],
      confidence: output[topIndex],
    );
  }

  @override
  Future<void> close() async {
    _closed = true;
    final runner = _inferenceRunner;
    final interpreter = _interpreter;
    _inferenceRunner = null;
    _interpreter = null;
    _labels = null;
    if (runner != null && interpreter != null) {
      await closePhotoInferenceRunner(runner, interpreter);
    }
  }
}
