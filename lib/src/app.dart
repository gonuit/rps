import 'dart:io';

import 'package:pub_semver/pub_semver.dart';
import 'package:rps/src/rps.dart';
import 'package:rps/src/version.dart';

/// Runs rps with the command line [arguments] and returns its exit code.
Future<int> runRps(List<String> arguments) {
  return runApp(
    arguments,
    console: Console(sink: stdout),
    errorSink: stderr,
    environment: const SystemEnvironment(),
    platform: const SystemPlatform(),
    fs: const SystemFileSystem(),
    clock: const SystemClock(),
  );
}

/// Puts rps together from the given parts and runs it with [arguments].
///
/// The commands of scripts run as real processes, unless [executor] is given.
Future<int> runApp(
  List<String> arguments, {
  required Console console,
  required StringSink errorSink,
  required Environment environment,
  required Platform platform,
  required FileSystem fs,
  required Clock clock,
  Executor? executor,
}) {
  final stateDirectory = environment.stateDirectory;
  return runCli(
    arguments,
    console: console,
    errorSink: errorSink,
    environment: environment,
    platform: platform,
    fs: fs,
    projects: FileProjectRepository(fs),
    logs: FileRunLogRepository(fs: fs, clock: clock),
    workspaces: FileWorkspaceRepository(fs),
    createExecutor: (shell) => executor ?? ProcessExecutor(shell: shell),
    updateChecker: stateDirectory == null
        ? null
        : UpdateChecker(
            currentVersion: Version.parse(rpsVersion),
            packageName: 'rps',
            registry: PubDevApi(userAgent: 'rps/$rpsVersion'),
            state: FileUpdateStateRepository(stateDirectory, fs: fs),
            clock: clock,
          ),
  );
}
