/// Receives the output of a command that runs without a terminal.
class CommandOutput {
  /// Called with every line the command writes to stdout.
  final void Function(String line) onOutput;

  /// Called with every line the command writes to stderr.
  final void Function(String line) onError;

  /// Completes when the command should be stopped.
  final Future<void>? cancelled;

  /// Creates a [CommandOutput].
  const CommandOutput({
    required this.onOutput,
    required this.onError,
    this.cancelled,
  });
}
