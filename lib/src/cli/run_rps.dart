import 'dart:io';

import 'package:rps/src/cli/cli_runner.dart';
import 'package:rps/src/rps.dart';
import 'package:rps/src/update_check/clock.dart';
import 'package:rps/src/utils/environment.dart';

/// Runs rps with the command line [arguments] and returns its exit code.
Future<int> runRps(List<String> arguments) {
  return runCli(
    arguments,
    console: Console(sink: stdout),
    errorSink: stderr,
    environment: const SystemEnvironment(),
    platform: const SystemPlatform(),
    fs: const SystemFileSystem(),
    clock: const SystemClock(),
  );
}
