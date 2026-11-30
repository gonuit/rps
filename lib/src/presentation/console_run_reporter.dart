import 'package:rps/src/domain/domain.dart';
import 'package:rps/src/presentation/presentation.dart';

/// A [RunReporter] that prints the progress of a run.
class ConsoleRunReporter implements RunReporter {
  static const _colors = [lightBlue, violet, green, yellow, blue];

  /// Where the progress is printed.
  final Console console;

  /// Where errors and the error output of commands are printed.
  final Console errors;

  /// Creates a [ConsoleRunReporter].
  ConsoleRunReporter(this.console, {Console? errors})
      : errors = errors ?? console;

  @override
  bool get keepsOutput => false;

  String _prefix(RunBranch branch) => _colors[branch.index % _colors.length](
        '[${branch.label.padRight(branch.width)}]',
      );

  void _print(RunBranch? branch, String text) {
    if (branch == null) {
      console.writeln(text);
      return;
    }
    for (final line in text.trimRight().split('\n')) {
      console.writeln('${_prefix(branch)} $line');
    }
  }

  @override
  void scriptStarted(
    Context context, {
    required bool isHook,
    (int, int)? step,
    String? directory,
    RunBranch? branch,
  }) {
    final basePath = context.basePath;
    if (isHook) {
      basePath.last = blue(basePath.last.substring(1));
    }
    _print(
      branch,
      [
        boldGreen('>'),
        ...basePath,
        if (step != null) gray('[${step.$1}/${step.$2}]'),
        if (directory != null) gray('($directory)'),
      ].join(' '),
    );
  }

  @override
  void commandStarted(String command, {RunBranch? branch}) =>
      _print(branch, '${boldGreen(r'$')} ${bold(command)}\n');

  @override
  void commandFinished(CommandResult result, {RunBranch? branch}) {
    if (branch == null) console.writeln();
  }

  @override
  void commandFailed(CommandResult result, {RunBranch? branch}) {}

  @override
  void referenceStarted(String command, {RunBranch? branch}) =>
      _print(branch, '${boldGreen(r'$ rps')} ${bold(command)}\n');

  @override
  void confirmationSkipped(String message, {RunBranch? branch}) =>
      _print(branch, '${bold(yellow('?'))} $message\n');

  @override
  void confirmed() => console.writeln();

  @override
  void parallelStarted(String path, int count, {RunBranch? branch}) => _print(
        branch,
        '${boldGreen('>')} $path ${gray('($count in parallel)')}\n',
      );

  @override
  void parallelFinished({RunBranch? branch}) {
    if (branch == null) console.writeln();
  }

  @override
  void output(String line, {required RunBranch branch}) =>
      console.writeOutput(line, prefix: '${_prefix(branch)} ');

  @override
  void errorOutput(String line, {required RunBranch branch}) =>
      errors.writeOutput(line, prefix: '${_prefix(branch)} ');

  @override
  void branchFailed(RunBranch branch, String message) =>
      errors.writeln('${_prefix(branch)} ${boldRed('Error!')} $message');

  @override
  void packageStarted(WorkspacePackage package) => console.writeln(
        '${boldGreen('▶')} ${bold(package.name)} '
        '${gray('(${package.relativePath})')}\n',
      );

  @override
  void packageFailed(String message) =>
      errors.writeln('${boldRed('Error!')} $message');

  @override
  void workspaceFinished(String script, int count) => console.writeln(
        '${boldGreen('✓')} Ran "$script" in $count package(s).',
      );
}
