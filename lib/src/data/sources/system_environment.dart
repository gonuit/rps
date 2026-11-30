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
  bool get hasTerminal {
    if (!io.stdin.hasTerminal) return false;
    // Dart reports other devices, such as /dev/null, as terminals too.
    try {
      io.stdin.echoMode;
      return true;
    } on io.StdinException {
      return false;
    }
  }

  @override
  bool get stdoutHasTerminal => io.stdout.hasTerminal;

  @override
  bool get stderrHasTerminal => io.stderr.hasTerminal;

  @override
  bool get noColor =>
      isNoColorValue(_value(EnvironmentVariable.noColor)) ||
      variables['TERM'] == 'dumb';

  @override
  bool get updateCheckDisabled =>
      isCIValue(_value(EnvironmentVariable.noUpdateCheck));

  @override
  bool get assumeYes => switchValue(_value(EnvironmentVariable.yes)) ?? false;

  @override
  bool get isAgent => isAgentIn(variables);

  @override
  bool? get quiet => switchValue(_value(EnvironmentVariable.quiet));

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

  // Set by Claude Code and Codex, or by any agent that follows the
  // `AI_AGENT` or `AGENT` convention.
  static const _agentVariables = [
    'AI_AGENT',
    'AGENT',
    'CLAUDECODE',
    'CODEX_CI',
    'CODEX_THREAD_ID',
  ];

  /// Whether the [environment] variables are those of an AI coding agent.
  ///
  /// `RPS_AGENT` overrides the detection.
  static bool isAgentIn(Map<String, String> environment) {
    final override = switchValue(environment[EnvironmentVariable.agent.key]);
    if (override != null) return override;
    return _agentVariables.any((name) => isCIValue(environment[name])) ||
        environment['CURSOR_EXTENSION_HOST_ROLE'] == 'agent-exec';
  }

  /// Reads [value] of a switch of rps, such as `RPS_YES`.
  ///
  /// Returns `null` for a value that is neither on nor off, so a mistyped
  /// value never turns anything on.
  static bool? switchValue(String? value) {
    return switch (value?.trim().toLowerCase()) {
      '1' || 'true' || 'yes' || 'on' => true,
      '0' || 'false' || 'no' || 'off' => false,
      _ => null,
    };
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
