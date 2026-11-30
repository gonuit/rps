/// Environment variables that rps reads.
enum EnvironmentVariable {
  /// Confirms scripts without asking.
  yes('RPS_YES', 'Same as --yes.'),

  /// Disables colors.
  noColor('NO_COLOR', 'Same as --no-color.'),

  /// Turns the update check off.
  noUpdateCheck('RPS_NO_UPDATE_CHECK', 'Turns the update check off.'),

  /// Set by CI systems.
  ci('CI', 'Turns the menu and the update check off.');

  /// The name of the variable.
  final String key;

  /// What setting it does, for the help text.
  final String help;

  const EnvironmentVariable(this.key, this.help);
}
