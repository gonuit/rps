import 'package:rps/src/rps.dart';
import 'package:rps/src/models/interpreter.dart';

/// A command interpreter that runs scripts.
sealed class Shell {
  /// Creates a [Shell].
  const Shell();

  /// Returns the shell for [interpreter], or the default one of [platform].
  factory Shell.of(Interpreter? interpreter, Platform platform) {
    if (!platform.isWindows && interpreter is WindowsInterpreter) {
      throw RpsConfigException(
        'The Windows interpreter cannot be used '
        'on ${platform.operatingSystem}.',
      );
    }
    if (!platform.isLinux &&
        !platform.isMacOS &&
        interpreter is UnixInterpreter) {
      throw RpsConfigException(
        'The Unix interpreter cannot be used on ${platform.operatingSystem}.',
      );
    }
    return switch (interpreter) {
      null => platform.isWindows ? const PowerShell() : const PosixShell(),
      WindowsInterpreter.powershell => const PowerShell(),
      _ => PosixShell(interpreter.value),
    };
  }

  /// The program that is started.
  String get executable;

  /// Arguments of [executable] that make it run [command].
  List<String> arguments(String command);

  /// Quotes [argument] so the shell passes it to the command literally.
  String quote(String argument);
}

/// sh, bash and zsh.
class PosixShell extends Shell {
  static final _safe = RegExp(r'^[A-Za-z0-9_@%+=:,./-]+$');

  @override
  final String executable;

  /// Creates a [PosixShell] that starts [executable].
  const PosixShell([this.executable = 'bash']);

  @override
  List<String> arguments(String command) => ['-c', command];

  @override
  String quote(String argument) {
    if (argument.isEmpty) return "''";
    if (_safe.hasMatch(argument)) return argument;
    return "'${argument.replaceAll("'", r"'\''")}'";
  }
}

/// Windows PowerShell.
class PowerShell extends Shell {
  static final _safe = RegExp(r'^[A-Za-z0-9_+=:./\\-]+$');

  // Without this PowerShell reports every failed program as exit code 1.
  static const _exit = r'if (-not $?) { '
      r'if ($LASTEXITCODE) { exit $LASTEXITCODE } else { exit 1 } }';

  /// Creates a [PowerShell].
  const PowerShell();

  @override
  String get executable => 'powershell';

  @override
  List<String> arguments(String command) => ['-Command', '$command\n$_exit'];

  @override
  String quote(String argument) {
    if (argument.isEmpty) return "'\"\"'";
    if (_safe.hasMatch(argument)) return argument;
    final escaped = argument.replaceAll("'", "''").replaceAll('"', r'\"');
    return "'$escaped'";
  }
}
