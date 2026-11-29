import 'package:rps/src/rps.dart';
import 'package:rps/src/version.dart';

/// Prints the current rps version.
void printVersion(Console console) {
  console
    ..writeln()
    ..writeln('📝 rps version: ${bold(rpsVersion)}')
    ..writeln();
}
