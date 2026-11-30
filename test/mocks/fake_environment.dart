import 'package:rps/src/rps.dart';

class FakeEnvironment implements Environment {
  @override
  final bool isCI;
  @override
  final bool hasTerminal;
  @override
  final bool stdoutHasTerminal;
  @override
  final bool stderrHasTerminal;
  @override
  final bool noColor;
  @override
  final bool updateCheckDisabled;
  @override
  final bool assumeYes;
  @override
  final String? stateDirectory;
  @override
  final bool isAgent;
  @override
  final bool? quiet;
  @override
  final Map<String, String> variables;

  const FakeEnvironment({
    this.isCI = false,
    this.hasTerminal = true,
    this.stdoutHasTerminal = true,
    this.stderrHasTerminal = true,
    this.noColor = false,
    this.updateCheckDisabled = false,
    this.assumeYes = false,
    this.stateDirectory,
    this.isAgent = false,
    this.quiet,
    this.variables = const {},
  });
}
