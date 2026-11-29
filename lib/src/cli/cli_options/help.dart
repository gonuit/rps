import 'package:rps/src/rps.dart';
import 'package:rps/src/cli/arguments.dart';
import 'package:rps/src/version.dart';

/// Prints usage information.
void printHelp(Console console) {
  console
    ..writeln(
        '${bold('Run Pubspec Script')} (${boldGreen('rps')}) ${bold('v$rpsVersion')}')
    ..writeln()
    ..writeln('${bold('Usage')}:')
    ..writeln('  rps [options] <script> [arguments]')
    ..writeln('  rps [options] run <script> [arguments]')
    ..writeln('  rps --all [options] <script> [arguments]')
    ..writeln('  rps ls [--json]')
    ..writeln()
    ..writeln('${bold('Options')}:')
    ..writeln(RpsArguments.optionsUsage)
    ..writeln()
    ..writeln('${bold('Commands')}:')
    ..writeln('  Call without arguments to select a script to run.')
    ..writeln('  ls [--json]                List all scripts. '
        'Add --json for machine-readable output.')
    ..writeln('  run <script> [arguments]   Run a script from pubspec.yaml '
        'or rps.yaml. "run" can be omitted.')
    ..writeln()
    ..writeln('${bold('Environment')}:')
    ..writeln('  RPS_YES=1                  Same as --yes.')
    ..writeln('  NO_COLOR=1                 Same as --no-color.')
    ..writeln('  RPS_NO_UPDATE_CHECK=1      Turns the update check off.')
    ..writeln('  CI=1                       Turns the menu and the update '
        'check off.')
    ..writeln();
}
