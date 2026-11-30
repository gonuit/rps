import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:path/path.dart' as p;
import 'package:rps/src/domain/domain.dart';

class _Cancelled implements Exception {
  const _Cancelled();
}

// The end of the output of a command. Everything is written to a log from
// the moment the output is longer than the part that is kept.
class _KeptOutput {
  final int _length;
  final RunLog? Function() _openLog;
  final _tail = ListQueue<String>();
  var _lines = 0;
  var _logOpened = false;
  RunLog? _log;

  _KeptOutput(this._length, this._openLog);

  void add(String line) {
    _lines++;
    _tail.addLast(line);
    if (_tail.length <= _length) return;
    if (_logOpened) {
      _log?.add(line);
    } else {
      _logOpened = true;
      _log = _openLog();
      _tail.forEach(_log?.add ?? (_) {});
    }
    _tail.removeFirst();
  }

  void discard() => _log?.discard();

  CommandResult result(int exitCode, Duration elapsed) {
    return CommandResult(
      exitCode: exitCode,
      elapsed: elapsed,
      output: _tail.toList(),
      hiddenLines: _lines - _tail.length,
      log: _log?.close(),
    );
  }
}

class _Branch {
  final RunBranch info;
  final Future<void> cancelled;
  var isCancelled = false;

  _Branch({required this.info, required this.cancelled}) {
    cancelled.then((_) => isCancelled = true).ignore();
  }

  String get label => info.label;
}

/// Runs the commands of a resolved script.
class ScriptRunner {
  /// The executor used to run shell commands.
  final Executor executor;

  /// Receives what happens during the run.
  final RunReporter reporter;

  /// Whether commands are reported instead of being run.
  final bool dryRun;

  /// How many of the last lines of a kept output are reported.
  final int outputTail;

  /// Whether scripts are confirmed without asking.
  final bool assumeYes;

  /// Whether the user can be asked questions.
  final bool interactive;

  /// Asks the questions of scripts that need confirmation.
  final Prompt prompt;

  final FileSystem _fs;
  final RunLogRepository? _logs;
  final Map<String, String> _processEnvironment;
  final _envFiles = <String, Map<String, String>>{};

  /// Creates a [ScriptRunner].
  ScriptRunner({
    required this.executor,
    required this.reporter,
    required this.prompt,
    required FileSystem fs,
    this.dryRun = false,
    this.outputTail = 40,
    RunLogRepository? logs,
    this.assumeYes = false,
    this.interactive = false,
    Map<String, String> processEnvironment = const {},
  })  : _fs = fs,
        _logs = logs,
        _processEnvironment = processEnvironment;

  /// Runs [events] in order and stops at the first command that fails.
  ///
  /// Asks for the confirmations first, unless [confirm] is disabled.
  Future<void> run(List<ExecutionEvent> events, {bool confirm = true}) async {
    if (confirm) this.confirm(events);
    await _run(events, null);
  }

  Future<void> _run(List<ExecutionEvent> events, _Branch? branch) async {
    for (final event in events) {
      if (branch != null && branch.isCancelled) throw const _Cancelled();
      switch (event) {
        case ConfirmationRequired():
          if (dryRun) {
            reporter.confirmationSkipped(event.message, branch: branch?.info);
          }
        case CommandExecuted():
          await _execute(event, branch);
        case CommandReferenced():
          reporter.scriptStarted(
            event.context,
            isHook: event.isHook,
            step: event.step,
            branch: branch?.info,
          );
          reporter.referenceStarted(event.command, branch: branch?.info);
        case ParallelExecuted():
          await _parallel(event, branch);
      }
    }
  }

  Iterable<ExecutionEvent> _flatten(List<ExecutionEvent> events) sync* {
    for (final event in events) {
      yield event;
      if (event is ParallelExecuted) {
        for (final branch in event.branches) {
          yield* _flatten(branch.events);
        }
      }
    }
  }

  /// Fails when a command of [events] cannot be built.
  void validate(List<ExecutionEvent> events) {
    for (final event in _flatten(events).whereType<CommandExecuted>()) {
      event.compile(shell: event.settings.shell ?? executor.shell);
    }
  }

  /// Asks for every confirmation that [events] need.
  void confirm(List<ExecutionEvent> events) {
    if (dryRun || assumeYes) return;
    final confirmations =
        _flatten(events).whereType<ConfirmationRequired>().toSet();
    for (final confirmation in confirmations) {
      if (!interactive) {
        throw RpsUsageException(
          'The script "${confirmation.path}" asks for confirmation: '
          '${confirmation.message}',
          hint: 'Run it with "rps --yes <script>" or set RPS_YES=1 to confirm.',
        );
      }
      final answer = prompt.ask('${confirmation.message} (y/N)');
      if (!answer.trim().toLowerCase().startsWith('y')) {
        throw RpsException('Cancelled.');
      }
    }
    if (confirmations.isNotEmpty) reporter.confirmed();
  }

  String _base(ExecutionSettings settings) =>
      settings.baseDirectory ?? _fs.currentDirectoryPath;

  String? _workingDirectory(CommandExecuted event) {
    final settings = event.settings;
    final directory = settings.cwd;
    if (directory == null) return settings.baseDirectory;
    final path = p.normalize(p.join(_base(settings), directory));
    if (!_fs.directoryExists(path)) {
      throw RpsConfigException(
        'The working directory "$directory" of the script '
        '"${event.context.basePath.join(' ')}" does not exist.',
      );
    }
    return path;
  }

  Map<String, String> _envFile(String file, ExecutionSettings settings) {
    final path = p.normalize(p.join(_base(settings), file));
    return _envFiles.putIfAbsent(path, () {
      if (!_fs.fileExists(path)) {
        throw RpsConfigException('The env file "$file" does not exist.');
      }
      return parseEnvFile(_fs.readFile(path), path: file);
    });
  }

  Map<String, String>? _environment(CommandExecuted event) {
    final settings = event.settings;
    final environment = <String, String>{};
    for (final file in settings.envFiles) {
      final values = _envFile(file, settings);
      for (final MapEntry(key: name, :value) in values.entries) {
        if (!_processEnvironment.containsKey(name)) environment[name] = value;
      }
    }
    environment.addAll(settings.env);
    return environment.isEmpty ? null : environment;
  }

  Future<void> _execute(CommandExecuted event, _Branch? branch) async {
    reporter.scriptStarted(
      event.context,
      isHook: event.isHook,
      step: event.step,
      directory: event.settings.cwd,
      branch: branch?.info,
    );
    final shell = event.settings.shell ?? executor.shell;
    final command = event.compile(shell: shell);
    reporter.commandStarted(command, branch: branch?.info);
    if (dryRun) return;

    final info = branch?.info;
    final kept = reporter.keepsOutput
        ? _KeptOutput(
            outputTail,
            () => _logs?.open(
              [if (info != null) info.label, ...event.context.basePath]
                  .join(' '),
            ),
          )
        : null;
    final watch = Stopwatch()..start();
    final exitCode = await executor.execute(
      command,
      shell: shell,
      environment: _environment(event),
      workingDirectory: _workingDirectory(event),
      output: switch ((kept, info)) {
        (final kept?, _) => CommandOutput(
            onOutput: kept.add,
            onError: kept.add,
            cancelled: branch?.cancelled,
          ),
        (null, final info?) => CommandOutput(
            onOutput: (line) => reporter.output(line, branch: info),
            onError: (line) => reporter.errorOutput(line, branch: info),
            cancelled: branch?.cancelled,
          ),
        (null, null) => null,
      },
    );
    if (branch != null && branch.isCancelled) {
      kept?.discard();
      throw const _Cancelled();
    }
    if (exitCode != 0) {
      reporter.commandFailed(
        kept?.result(exitCode, watch.elapsed) ??
            CommandResult(exitCode: exitCode, elapsed: watch.elapsed),
        branch: info,
      );
      throw ScriptFailedException(
        branch == null
            ? 'Command ended with a non zero exit code ($exitCode).'
            : 'The command "${branch.label}" ended with '
                'a non zero exit code ($exitCode).',
        exitCode: exitCode,
      );
    }
    kept?.discard();
    reporter.commandFinished(
      CommandResult(exitCode: exitCode, elapsed: watch.elapsed),
      branch: info,
    );
  }

  Future<void> _parallel(ParallelExecuted event, _Branch? parent) async {
    final count = event.branches.length;
    reporter.parallelStarted(event.path, count, branch: parent?.info);

    final cancel = Completer<void>();
    void stop() {
      if (!cancel.isCompleted) cancel.complete();
    }

    parent?.cancelled.then((_) => stop()).ignore();
    final labels = [
      for (final branch in event.branches)
        [if (parent != null) parent.label, branch.label].join(' '),
    ];
    final width = labels.map((label) => label.length).reduce(math.max);
    final branches = [
      for (final (index, label) in labels.indexed)
        _Branch(
          info: RunBranch(
            label: label,
            index: index,
            width: width,
            namesScript: event.branches[index].namesScript,
          ),
          cancelled: cancel.future,
        ),
    ];

    (Object, StackTrace)? failure;
    final failed = <String>[];
    Future<void> runBranch(int index) async {
      final branch = branches[index];
      try {
        await _run(event.branches[index].events, branch);
      } on _Cancelled {
        return;
      } catch (error, stackTrace) {
        failure ??= (error, stackTrace);
        failed.add(branch.label);
        if (event.failFast) {
          stop();
        } else {
          final message = error is RpsException ? error.message : '$error';
          reporter.branchFailed(branch.info, message);
        }
      }
    }

    if (dryRun) {
      for (var index = 0; index < count; index++) {
        await runBranch(index);
      }
    } else {
      await Future.wait([
        for (var index = 0; index < count; index++) runBranch(index),
      ]);
    }

    if (failure case (final error, final stackTrace)) {
      if (event.failFast) Error.throwWithStackTrace(error, stackTrace);
      throw ScriptFailedException(
        '${failed.length} of $count failed: ${failed.join(', ')}.',
        exitCode: error is RpsException ? error.exitCode : ExitCodes.error,
      );
    }
    if (parent != null && parent.isCancelled) throw const _Cancelled();
    reporter.parallelFinished(branch: parent?.info);
  }
}
