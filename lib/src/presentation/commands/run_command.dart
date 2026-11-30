import 'dart:async';
import 'package:rps/src/domain/domain.dart';

/// The `run` command that executes a script defined in pubspec.yaml.
class RunCommand {
  final FutureOr<ScriptsSource> Function() _getScriptsSource;

  /// Runs the commands of the script.
  final ScriptRunner runner;

  final Platform _platform;

  /// Creates a [RunCommand].
  RunCommand({
    required this.runner,
    required FutureOr<ScriptsSource> Function() getScriptsSource,
    required Platform platform,
  })  : _getScriptsSource = getScriptsSource,
        _platform = platform;

  /// Runs the script that [arguments] point to, with its hooks.
  Future<void> run(List<String> arguments) async {
    final source = await _getScriptsSource();
    final parser = ScriptsParser(source: source, platform: _platform);

    final events = parser.resolve(parser.scriptPath(arguments));

    await runner.run(events);
  }
}
