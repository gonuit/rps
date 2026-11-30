import 'dart:math';

import 'package:rps/src/version.dart';
import 'package:rps/src/domain/domain.dart';
import 'package:rps/src/presentation/presentation.dart';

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
        '${variable.help}');
  }
  console.writeln();
}
