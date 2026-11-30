import 'package:rps/src/domain/domain.dart';
import 'package:rps/src/presentation/presentation.dart';

/// A [RunReporter] that prints one line for a command that succeeds and
/// the end of the output for one that fails.
class QuietRunReporter implements RunReporter {
  /// Where the progress is printed.
  final Console console;

  /// Where the errors of rps are printed.
  final Console errors;

  final _titles = <String, String>{};
  final _commands = <String, String>{};
  String? _package;

  /// Creates a [QuietRunReporter].
  QuietRunReporter(this.console, {Console? errors})
      : errors = errors ?? console;

  @override
  bool get keepsOutput => true;

  String _key(RunBranch? branch) =>
      branch == null ? '' : '${branch.index} ${branch.label}';

  String _seconds(CommandResult result) =>
      '${(result.elapsed.inMilliseconds / 1000).toStringAsFixed(1)}s';

  @override
  void scriptStarted(
    Context context, {
    required bool isHook,
    (int, int)? step,
    String? directory,
    RunBranch? branch,
  }) {
    final path = context.basePath;
    if (isHook) path.last = path.last.substring(1);
    // Commands that run together are told apart by their labels.
    final label =
        branch == null || branch.namesScript ? _package : branch.label;
    _titles[_key(branch)] = [
      if (label != null) '$label:',
      ...path,
      if (step != null) '[${step.$1}/${step.$2}]',
    ].join(' ');
  }

  @override
  void commandStarted(String command, {RunBranch? branch}) =>
      _commands[_key(branch)] = command;

  @override
  void commandFinished(CommandResult result, {RunBranch? branch}) {
    console.writeln(
      '${boldGreen('✓')} ${_titles[_key(branch)]} '
      '${gray('(${_seconds(result)})')}',
    );
  }

  @override
  void commandFailed(CommandResult result, {RunBranch? branch}) {
    final key = _key(branch);
    console
      ..writeln(
        '${boldRed('✗')} ${_titles[key]} '
        '${gray('(exit ${result.exitCode}, ${_seconds(result)})')}',
      )
      ..writeln('${boldGreen(r'$')} ${bold(_commands[key] ?? '')}');
    if (result.hiddenLines > 0) {
      final log = result.log;
      console.writeln(
        gray(
          log == null
              ? '... ${result.hiddenLines} earlier lines are not shown.'
              : '... ${result.hiddenLines} earlier lines are in $log',
        ),
      );
    }
    result.output.forEach(console.writeOutput);
  }

  @override
  void output(String line, {required RunBranch branch}) {}

  @override
  void errorOutput(String line, {required RunBranch branch}) {}

  @override
  void referenceStarted(String command, {RunBranch? branch}) {}

  @override
  void confirmationSkipped(String message, {RunBranch? branch}) {}

  @override
  void confirmed() {}

  @override
  void parallelStarted(String path, int count, {RunBranch? branch}) {}

  @override
  void parallelFinished({RunBranch? branch}) {}

  @override
  void branchFailed(RunBranch branch, String message) => errors.writeln(
        '${boldRed('Error!')} ${branch.label}: $message',
      );

  @override
  void packageStarted(WorkspacePackage package) => _package = package.name;

  @override
  void packageFailed(String message) =>
      errors.writeln('${boldRed('Error!')} $message');

  @override
  void workspaceFinished(String script, int count) => console.writeln(
        '${boldGreen('✓')} Ran "$script" in $count package(s).',
      );
}
