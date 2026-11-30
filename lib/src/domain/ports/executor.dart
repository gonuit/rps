import 'package:rps/src/domain/domain.dart';

/// Runs commands in a shell.
abstract class Executor {
  /// The shell used when a command does not name its own.
  final Shell shell;

  /// Creates an [Executor].
  const Executor({required this.shell});

  /// Runs [command] in [shell], or in the default one, and returns its
  /// exit code.
  ///
  /// [environment] is added to the environment of this process. The command
  /// uses the terminal of this process, unless [output] is given: then its
  /// output is passed there line by line and it gets no input.
  Future<int> execute(
    String command, {
    Shell? shell,
    Map<String, String>? environment,
    String? workingDirectory,
    CommandOutput? output,
  });
}
