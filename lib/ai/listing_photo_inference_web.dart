import 'package:flutter_litert/flutter_litert.dart';

Future<IsolateInterpreter> createPhotoInferenceRunner(
  Interpreter interpreter,
) => IsolateInterpreter.createFromInterpreter(interpreter);

Future<void> closePhotoInferenceRunner(
  IsolateInterpreter runner,
  Interpreter interpreter,
) => runner.close();
