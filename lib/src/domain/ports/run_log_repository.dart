/// Keeps the whole output of commands for later reading.
abstract interface class RunLogRepository {
  /// Starts the log of the command [name], or returns `null` when it
  /// cannot be kept.
  RunLog? open(String name);
}

/// The output of one command, written while the command runs.
abstract interface class RunLog {
  /// Adds a [line] of the output.
  void add(String line);

  /// Ends the log and returns where it is, or `null` when it could not be
  /// written.
  String? close();

  /// Ends the log and removes it.
  void discard();
}
