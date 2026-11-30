import 'package:rps/src/rps.dart';

import 'fake_prompt.dart';

/// A [ScriptRunner] that prints its progress to [console].
ScriptRunner consoleRunner({
  required Executor executor,
  required Console console,
  Console? errors,
  bool dryRun = false,
  bool assumeYes = false,
  bool interactive = false,
  Prompt? prompt,
  FileSystem fs = const SystemFileSystem(),
  Map<String, String> processEnvironment = const {},
}) {
  return ScriptRunner(
    executor: executor,
    reporter: ConsoleRunReporter(console, errors: errors),
    prompt: prompt ?? FakePrompt(),
    fs: fs,
    dryRun: dryRun,
    assumeYes: assumeYes,
    interactive: interactive,
    processEnvironment: processEnvironment,
  );
}
