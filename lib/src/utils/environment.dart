import 'dart:io';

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

  /// The value of the variable in this process, if set.
  String? get value => Platform.environment[key];
}

/// Provides information about the runtime environment.
abstract interface class Environment {
  /// Whether the process is running in a CI environment.
  bool get isCI;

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
}

/// Default [Environment] backed by platform environment variables.
class SystemEnvironment implements Environment {
  /// Creates a [SystemEnvironment].
  const SystemEnvironment();

  @override
  bool get hasTerminal => stdin.hasTerminal;

  @override
  bool get stdoutHasTerminal => stdout.hasTerminal;

  @override
  bool get stderrHasTerminal => stderr.hasTerminal;

  @override
  bool get noColor =>
      isNoColorValue(EnvironmentVariable.noColor.value) ||
      Platform.environment['TERM'] == 'dumb';

  @override
  bool get updateCheckDisabled =>
      isCIValue(EnvironmentVariable.noUpdateCheck.value);

  @override
  bool get assumeYes => isCIValue(EnvironmentVariable.yes.value);

  @override
  bool get isCI => isCIValue(EnvironmentVariable.ci.value);

  @override
  String? get stateDirectory => stateDirectoryOf(
        Platform.environment,
        isWindows: Platform.isWindows,
        isMacOS: Platform.isMacOS,
      );

  /// Returns the state directory for the given [environment] variables.
  static String? stateDirectoryOf(
    Map<String, String> environment, {
    required bool isWindows,
    required bool isMacOS,
  }) {
    String? variable(String name) {
      final value = environment[name];
      return value == null || value.isEmpty ? null : value;
    }

    final home = variable('HOME');
    final String? base;
    if (isWindows) {
      base = variable('APPDATA');
    } else if (isMacOS) {
      base = home == null ? null : '$home/Library/Application Support';
    } else {
      base = variable('XDG_CONFIG_HOME') ??
          (home == null ? null : '$home/.config');
    }
    if (base == null) return null;
    return isWindows ? '$base\\rps' : '$base/rps';
  }

  /// Whether [value] of an on/off variable such as `CI` turns it on.
  static bool isCIValue(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    return normalized.isNotEmpty && normalized != 'false' && normalized != '0';
  }

  /// Whether [value] of the `NO_COLOR` variable disables colors.
  static bool isNoColorValue(String? value) =>
      value != null && value.isNotEmpty;
}
