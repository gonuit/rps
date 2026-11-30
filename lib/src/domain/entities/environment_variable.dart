/// Environment variables that rps reads.
enum EnvironmentVariable {
  /// Confirms scripts without asking.
  yes('RPS_YES'),

  /// Shows the output of a command only when it fails.
  quiet('RPS_QUIET'),

  /// Overrides the detection of an AI agent.
  agent('RPS_AGENT'),

  /// Disables colors.
  noColor('NO_COLOR'),

  /// Turns the update check off.
  noUpdateCheck('RPS_NO_UPDATE_CHECK'),

  /// Set by CI systems.
  ci('CI');

  /// The name of the variable.
  final String key;

  const EnvironmentVariable(this.key);
}
