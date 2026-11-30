import 'package:rps/src/domain/domain.dart';

/// Receives what happens while scripts run, to show it to the user.
///
/// A `branch` is given for what happens inside commands that run at the
/// same time.
abstract interface class RunReporter {
  /// Whether the output of a command is kept and passed to [commandFailed]
  /// when the command ends, instead of being shown while it runs.
  ///
  /// The commands then have no terminal and no input.
  bool get keepsOutput;

  /// The script, hook or step of [context] starts.
  void scriptStarted(
    Context context, {
    required bool isHook,
    (int, int)? step,
    String? directory,
    RunBranch? branch,
  });

  /// [command] is passed to the shell.
  void commandStarted(String command, {RunBranch? branch});

  /// The command has ended successfully.
  void commandFinished(CommandResult result, {RunBranch? branch});

  /// The command has ended with an exit code that is not zero.
  void commandFailed(CommandResult result, {RunBranch? branch});

  /// The script that [command] refers to starts.
  void referenceStarted(String command, {RunBranch? branch});

  /// A real run would ask [message] here.
  void confirmationSkipped(String message, {RunBranch? branch});

  /// Every confirmation has been given.
  void confirmed();

  /// [count] commands of the script at [path] start at the same time.
  void parallelStarted(String path, int count, {RunBranch? branch});

  /// All of the commands that ran at the same time have ended successfully.
  void parallelFinished({RunBranch? branch});

  /// A command of [branch] wrote [line] to its output.
  void output(String line, {required RunBranch branch});

  /// A command of [branch] wrote [line] to its error output.
  void errorOutput(String line, {required RunBranch branch});

  /// [branch] failed with [message], and the other ones go on.
  void branchFailed(RunBranch branch, String message);

  /// The script starts in [package] of a workspace.
  void packageStarted(WorkspacePackage package);

  /// The script failed in a package with [message].
  void packageFailed(String message);

  /// [script] has run in [count] packages of a workspace.
  void workspaceFinished(String script, int count);
}
