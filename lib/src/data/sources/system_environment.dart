import 'dart:io' as io;
import 'package:rps/src/domain/domain.dart';

/// Default [Environment] backed by platform environment variables.
class SystemEnvironment implements Environment {
  /// Creates a [SystemEnvironment].
  const SystemEnvironment();

  String? _value(EnvironmentVariable variable) => variables[variable.key];

  @override
  Map<String, String> get variables => io.Platform.environment;

  @override
  bool get hasTerminal => io.stdin.hasTerminal;

  @override
  bool get stdoutHasTerminal => io.stdout.hasTerminal;

  @override
  bool get stderrHasTerminal => io.stderr.hasTerminal;

  @override
  bool get noColor =>
      isNoColorValue(_value(EnvironmentVariable.noColor)) ||
      io.Platform.environment['TERM'] == 'dumb';

  @override
  bool get updateCheckDisabled =>
      isCIValue(_value(EnvironmentVariable.noUpdateCheck));

  @override
  bool get assumeYes => isCIValue(_value(EnvironmentVariable.yes));

  @override
  bool get isAgent => isAgentIn(variables);

  @override
  bool? get quiet {
    final value = _value(EnvironmentVariable.quiet);
    return value == null || value.isEmpty ? null : isCIValue(value);
  }

  @override
  bool get isCI => isCIValue(_value(EnvironmentVariable.ci));

  @override
  String? get stateDirectory => stateDirectoryOf(
        io.Platform.environment,
        isWindows: io.Platform.isWindows,
        isMacOS: io.Platform.isMacOS,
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

  // Set by Claude Code, Replit and Codex, or by any agent that follows the
  // `AI_AGENT` or `AGENT` convention.
  static const _agentVariables = [
    'AI_AGENT',
    'AGENT',
    'CLAUDECODE',
    'REPL_ID',
    'CODEX_CI',
    'CODEX_THREAD_ID',
  ];

  /// Whether the [environment] variables are those of an AI coding agent.
  ///
  /// `RPS_AGENT` overrides the detection.
  static bool isAgentIn(Map<String, String> environment) {
    final override = environment[EnvironmentVariable.agent.key];
    if (override != null && override.isNotEmpty) return isCIValue(override);
    return _agentVariables.any((name) => isCIValue(environment[name])) ||
        environment['CURSOR_EXTENSION_HOST_ROLE'] == 'agent-exec';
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
