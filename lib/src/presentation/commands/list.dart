import 'dart:convert';
import 'package:rps/src/domain/domain.dart';
import 'package:rps/src/presentation/presentation.dart';

/// The `ls` command that lists all available scripts.
class LsCommand {
  /// Knows the scripts of the project.
  final ScriptsParser parser;

  /// Creates an [LsCommand].
  LsCommand({required this.parser});

  /// Prints the scripts to [console], as JSON when [json] is set.
  void run(Console console, {bool json = false}) {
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
