import 'dart:math';

import 'package:rps/src/version.dart';
import 'package:rps/src/domain/domain.dart';
import 'package:rps/src/presentation/presentation.dart';

String _help(EnvironmentVariable variable) {
  return switch (variable) {
    EnvironmentVariable.yes => 'Same as --yes.',
    EnvironmentVariable.quiet =>
      'Same as --quiet. 0 keeps the full output for agents.',
    EnvironmentVariable.agent =>
      'Treats the caller as an AI agent, 0 as a person.',
    EnvironmentVariable.noColor => 'Same as --no-color.',
    EnvironmentVariable.noUpdateCheck => 'Turns the update check off.',
    EnvironmentVariable.ci => 'Turns the menu and the update check off.',
  };
}

/// Prints usage information, built from the definitions of the options,
/// commands and environment variables.
void printHelp(Console console) {
  const variables = EnvironmentVariable.values;
  final width = variables.map((variable) => variable.key.length).reduce(max);
  console
    ..writeln(
      '${bold('Run Pubspec Script')} (${boldGreen('rps')}) '
      '${bold('v$rpsVersion')}',
    )
    ..writeln()
    ..writeln('${bold('Usage')}:')
    ..writeln(RpsArguments.synopsis)
    ..writeln('  Call without arguments to select a script to run.')
    ..writeln()
    ..writeln('${bold('Options')}:')
    ..writeln(RpsArguments.optionsUsage)
    ..writeln()
    ..writeln('${bold('Commands')}:')
    ..writeln(RpsArguments.commandsUsage)
    ..writeln()
    ..writeln('${bold('Environment')}:');
  for (final variable in variables) {
    console.writeln('  ${'${variable.key}=1'.padRight(width + 2)}   '
        '${_help(variable)}');
  }
  console.writeln();
}
