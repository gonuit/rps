import 'package:rps/src/domain/domain.dart';

/// The `run` command that executes a script defined in pubspec.yaml.
class RunCommand {
  /// Knows the scripts of the project.
  final ScriptsParser parser;

  /// Runs the commands of the script.
  final ScriptRunner runner;

  /// Creates a [RunCommand].
  RunCommand({required this.parser, required this.runner});

  /// Runs the script that [arguments] point to, with its hooks.
  Future<void> run(List<String> arguments) async {
    await runner.run(parser.resolve(parser.scriptPath(arguments)));
  }
}
