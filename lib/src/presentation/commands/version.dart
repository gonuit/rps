import 'package:rps/src/version.dart';
import 'package:rps/src/presentation/presentation.dart';

/// Prints the current rps version.
void printVersion(Console console) {
  console
    ..writeln()
    ..writeln('📝 rps version: ${bold(rpsVersion)}')
    ..writeln();
}
