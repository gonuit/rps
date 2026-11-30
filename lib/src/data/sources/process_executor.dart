import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'package:rps/src/data/data.dart';
import 'package:rps/src/domain/domain.dart';

const _poll = Duration(milliseconds: 50);

// Asks the command and everything it started to end, and kills what is
// still running after [grace].
Future<void> _stop(
  io.Process process, {
  required Duration grace,
  required bool Function() hasExited,
}) async {
  if (io.Platform.isWindows) {
    try {
      await io.Process.run('taskkill', ['/T', '/F', '/PID', '${process.pid}']);
    } on io.ProcessException {
      process.kill();
    }
    return;
  }

  // The interpreter is paused so it cannot start anything new meanwhile.
  process.kill(io.ProcessSignal.sigstop);
  final started = descendantsOf(process.pid, await listProcesses());
  for (final entry in started) {
    io.Process.killPid(entry.pid, io.ProcessSignal.sigterm);
  }
  process.kill(io.ProcessSignal.sigterm);
  process.kill(io.ProcessSignal.sigcont);

  final watch = Stopwatch()..start();
  while (true) {
    await Future<void>.delayed(_poll);
    final running = await listProcesses();
    final left = {
      ...started.where(running.contains),
      if (!hasExited()) ...descendantsOf(process.pid, running),
    };
    if (hasExited() && left.isEmpty) return;
    if (watch.elapsed < grace) continue;
    for (final entry in left) {
      io.Process.killPid(entry.pid, io.ProcessSignal.sigkill);
    }
    if (!hasExited()) process.kill(io.ProcessSignal.sigkill);
    return;
  }
}

/// Executes [command] in the [shell] and returns its exit code.
///
/// [environment] is added to the environment of this process. The command
/// uses the terminal of this process, unless [output] is given: then its
/// output is passed there line by line and it gets no input.
///
/// A command that is told to stop gets [stopGrace] to end, together with
/// everything it started. What is still running then is killed.
Future<int> runProcess(
  String command, {
  required Shell shell,
  Map<String, String>? environment,
  String? workingDirectory,
  CommandOutput? output,
  Duration stopGrace = const Duration(seconds: 5),
}) async {
  final io.Process process;
  try {
    process = await io.Process.start(
      shell.executable,
      shell.arguments(command, captured: output != null),
      environment: environment,
      workingDirectory: workingDirectory,
      mode: output == null
          ? io.ProcessStartMode.inheritStdio
          : io.ProcessStartMode.normal,
    );
  } on io.ProcessException catch (err) {
    throw RpsException(
      'Cannot start the "${shell.executable}" interpreter. ${err.message}',
    );
  }

  var cancelled = false;
  var interrupted = false;
  var exited = false;
  Future<void>? stopping;
  void stop() =>
      stopping ??= _stop(process, grace: stopGrace, hasExited: () => exited);
  final lines = <StreamSubscription<String>>[];
  // Taken when listening starts: a stream that has already ended would
  // never complete a future asked for later.
  final finished = <Future<void>>[];
  if (output != null) {
    process.stdin.close().ignore();
    for (final (stream, onLine) in [
      (process.stdout, output.onOutput),
      (process.stderr, output.onError),
    ]) {
      final subscription = stream
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen(onLine);
      lines.add(subscription);
      finished.add(subscription.asFuture<void>());
    }
    output.cancelled?.then((_) {
      cancelled = true;
      stop();
    }).ignore();
  }

  final subscriptions = [
    // The terminal sends Ctrl-C to the command as well, so rps only waits
    // for it. On Windows a command whose output is read has a console of
    // its own, which Ctrl-C does not reach.
    io.ProcessSignal.sigint.watch().listen((_) {
      interrupted = true;
      if (io.Platform.isWindows && output != null) stop();
    }),
    if (!io.Platform.isWindows)
      io.ProcessSignal.sigterm.watch().listen((_) => stop()),
  ];
  try {
    final exitCode = await process.exitCode;
    exited = true;
    await stopping;
    if (!cancelled) {
      await Future.wait(finished)
          .timeout(const Duration(seconds: 1), onTimeout: () => const []);
    }
    // Windows has no exit code that tells of a command ended by Ctrl-C.
    if (io.Platform.isWindows && interrupted && exitCode != 0) {
      return ExitCodes.interrupted;
    }
    return exitCode < 0 ? 128 - exitCode : exitCode;
  } finally {
    for (final subscription in [...subscriptions, ...lines]) {
      await subscription.cancel();
    }
  }
}

/// An [Executor] that starts real processes.
class ProcessExecutor extends Executor {
  /// How long a command that is told to stop has to end.
  final Duration stopGrace;

  /// Creates a [ProcessExecutor].
  const ProcessExecutor({
    required super.shell,
    this.stopGrace = const Duration(seconds: 5),
  });

  @override
  Future<int> execute(
    String command, {
    Shell? shell,
    Map<String, String>? environment,
    String? workingDirectory,
    CommandOutput? output,
  }) {
    return runProcess(
      command,
      shell: shell ?? this.shell,
      environment: environment,
      workingDirectory: workingDirectory,
      output: output,
      stopGrace: stopGrace,
    );
  }
}
