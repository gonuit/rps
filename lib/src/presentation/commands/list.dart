import 'dart:async';
import 'dart:convert';
import 'package:rps/src/domain/domain.dart';
import 'package:rps/src/presentation/presentation.dart';

/// The `ls` command that lists all available scripts.
class LsCommand {
  final FutureOr<ScriptsSource> Function() _getScriptsSource;
  final Platform _platform;

  /// Creates an [LsCommand].
  LsCommand({
    required FutureOr<ScriptsSource> Function() getScriptsSource,
    required Platform platform,
  })  : _getScriptsSource = getScriptsSource,
        _platform = platform;

  /// Prints the scripts to [console], as JSON when [json] is set.
  Future<void> run(Console console, {bool json = false}) async {
    final source = await _getScriptsSource();
    final parser = ScriptsParser(source: source, platform: _platform);
    final commands = parser.listScripts();
    if (json) {
      console.writeln(
        const JsonEncoder.withIndent('  ')
            .convert(ScriptListDto.from(commands)),
      );
      return;
    }
    if (commands.isNotEmpty) {
      console.writeln('${bold('Scripts')}:');
      for (final command in commands) {
        console
          ..write('  ')
          ..write(lightBlue(command.path))
          ..write(' ')
          ..writeln('(${gray(command.summary)})');
        final errorMessage = command.errorMessage;
        if (errorMessage != null) {
          console
            ..write('    ')
            ..writeln(red(errorMessage));
        }
        if (command.description != null) {
          console
            ..write('    ')
            ..writeln(command.description);
        }
        final details = [
          if (command.declaredArguments.isNotEmpty)
            'Arguments: ${[
              for (final argument in command.declaredArguments)
                argument.isRequired
                    ? '--${argument.name}'
                    : '[--${argument.name}=${argument.defaultValue}]',
            ].join(' ')}',
          if (command.workingDirectory != null)
            'Runs in: ${command.workingDirectory}',
          if (command.confirmation != null) 'Asks for confirmation.',
        ];
        for (final detail in details) {
          console
            ..write('    ')
            ..writeln(gray(detail));
        }
      }
    }
  }
}
