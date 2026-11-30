/// Provides information about the runtime environment.
abstract interface class Environment {
  /// Whether the process is running in a CI environment.
  bool get isCI;

  /// Whether rps is started by an AI coding agent.
  bool get isAgent;

  /// Whether quiet output is turned on or off with `RPS_QUIET`, if set.
  bool? get quiet;

  /// Whether stdin is attached to a terminal, so the user can be prompted.
  bool get hasTerminal;

  /// Whether stdout is attached to a terminal.
  bool get stdoutHasTerminal;

  /// Whether stderr is attached to a terminal.
  bool get stderrHasTerminal;

  /// Whether colors are disabled with `NO_COLOR` or `TERM=dumb`.
  bool get noColor;

  /// Whether the update check is disabled with `RPS_NO_UPDATE_CHECK`.
  bool get updateCheckDisabled;

  /// Whether scripts are confirmed without asking, with `RPS_YES`.
  bool get assumeYes;

  /// Directory where rps keeps its state for this user, if one is known.
  String? get stateDirectory;

  /// The environment variables of the process.
  Map<String, String> get variables;
}
