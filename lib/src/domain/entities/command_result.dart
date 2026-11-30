/// How a command ended.
class CommandResult {
  /// The exit code of the command.
  final int exitCode;

  /// How long the command ran.
  final Duration elapsed;

  /// The last lines the command wrote, when its output was kept.
  final List<String> output;

  /// How many lines before [output] are left out.
  final int hiddenLines;

  /// The path of the file with everything the command wrote, if it was
  /// saved.
  final String? log;

  /// Creates a [CommandResult].
  const CommandResult({
    required this.exitCode,
    required this.elapsed,
    this.output = const [],
    this.hiddenLines = 0,
    this.log,
  });
}
