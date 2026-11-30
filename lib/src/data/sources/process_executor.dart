import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'package:rps/src/domain/domain.dart';

Future<void> _stop(io.Process process) async {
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
  try {
    await io.Process.run('pkill', ['-TERM', '-P', '${process.pid}']);
  } on io.ProcessException {
    // Without pkill only the interpreter itself is stopped.
  }
  process.kill(io.ProcessSignal.sigterm);
  process.kill(io.ProcessSignal.sigcont);
}

/// Executes [command] in the [shell] and returns its exit code.
///
/// [environment] is added to the environment of this process. The command
/// uses the terminal of this process, unless [output] is given: then its
/// output is passed there line by line and it gets no input.
Future<int> runProcess(
  String command, {
  required Shell shell,
  Map<String, String>? environment,
  String? workingDirectory,
  CommandOutput? output,
}) async {
  final io.Process process;
  try {
    process = await io.Process.start(
      shell.executable,
      shell.arguments(command),
      environment: environment,
      workingDirectory: workingDirectory,
      mode: output == null
          ? io.ProcessStartMode.inheritStdio
          : io.ProcessStartMode.normal,
    );
  } on io.ProcessException catch (err, st) {
    throw RpsException(
      'Cannot start the "${shell.executable}" interpreter. ${err.message}',
      err,
      st,
    );
  }

  var cancelled = false;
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
      return _stop(process);
    }).ignore();
  }

  final subscriptions = [
    io.ProcessSignal.sigint.watch().listen((_) {}),
    if (!io.Platform.isWindows)
      io.ProcessSignal.sigterm.watch().listen((_) => _stop(process)),
  ];
  try {
    final exitCode = await process.exitCode;
    if (!cancelled) {
      await Future.wait(finished)
          .timeout(const Duration(seconds: 1), onTimeout: () => const []);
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
  /// Creates a [ProcessExecutor].
  const ProcessExecutor({required super.shell});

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
    );
  }
}
