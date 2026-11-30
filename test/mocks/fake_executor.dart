import 'package:rps/src/rps.dart';

class FakeExecutor extends Executor {
  FakeExecutor({
    this.exitCode = 0,
    List<String>? executions,
    this.output = const [],
  })  : executions = executions ?? [],
        super(shell: const PosixShell());

  final int exitCode;

  /// Lines that every command writes when its output is captured.
  final List<String> output;
  final List<String> executions;
  final List<String?> workingDirectories = [];
  final List<Shell?> shells = [];
  final List<Map<String, String>?> environments = [];

  @override
  Future<int> execute(
    String command, {
    Shell? shell,
    Map<String, String>? environment,
    String? workingDirectory,
    CommandOutput? output,
  }) async {
    executions.add(command);
    workingDirectories.add(workingDirectory);
    shells.add(shell);
    environments.add(environment);
    this.output.forEach(output?.onOutput ?? (_) {});
    return exitCode;
  }
}
