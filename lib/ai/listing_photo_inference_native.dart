import 'package:flutter_litert/flutter_litert.dart';

Future<IsolateInterpreter> createPhotoInferenceRunner(
  Interpreter interpreter,
) => IsolateInterpreter.create(address: interpreter.address);

Future<void> closePhotoInferenceRunner(
  IsolateInterpreter runner,
  Interpreter interpreter,
) async {
  await runner.close();
  interpreter.close();
}
