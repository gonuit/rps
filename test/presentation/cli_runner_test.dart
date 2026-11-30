import 'package:rps/src/rps.dart';
import 'package:test/test.dart';

import '../mocks/fake_environment.dart';
import '../mocks/fake_executor.dart';
import '../mocks/fake_file_system.dart';
import '../mocks/fake_platform.dart';

const _pubspec = '''
name: app
scripts:
  ok: echo ok
  drop:
    \$confirm: true
    \$script: echo drop
''';

class _Run {
  final int exitCode;
  final String output;
  final String errors;
  final FakeExecutor executor;

  _Run(this.exitCode, this.output, this.errors, this.executor);
}

Future<_Run> _run(
  List<String> arguments,
  FakeEnvironment environment, {
  int exitCode = 0,
}) async {
  final out = StringBuffer();
  final errors = StringBuffer();
  final fs = FakeFileSystem(files: {'/project/pubspec.yaml': _pubspec});
  final executor = FakeExecutor(exitCode: exitCode, output: ['from command']);
  final code = await runCli(
    arguments,
    console: Console(sink: out),
    errorSink: errors,
    environment: environment,
    platform: const FakePlatform(),
    fs: fs,
    projects: FileProjectRepository(fs),
    logs: FileRunLogRepository(fs: fs),
    workspaces: FileWorkspaceRepository(fs),
    createExecutor: (_) => executor,
  );
  return _Run(code, out.toString(), errors.toString(), executor);
}

void main() {
  group('runCli', () {
    const agent = FakeEnvironment(isAgent: true);
    const person = FakeEnvironment(noColor: true);

    test('an agent gets quiet output without colors', () async {
      final run = await _run(['ok'], agent);

      expect(run.exitCode, 0);
      expect(run.output, startsWith('✓ ok ('));
      expect(run.output, isNot(contains('\x1B[')));
      expect(run.output, isNot(contains('from command')));
    });

    test('an agent sees the output of a command that fails', () async {
      final run = await _run(['ok'], agent, exitCode: 3);

      expect(run.exitCode, 3);
      expect(run.output, contains('✗ ok (exit 3, '));
      expect(run.output, contains('from command'));
    });

    test('--no-quiet and RPS_QUIET=0 give an agent the full output', () async {
      final flag = await _run(['--no-quiet', 'ok'], agent);
      final variable = await _run(
        ['ok'],
        const FakeEnvironment(isAgent: true, quiet: false),
      );

      expect(flag.output, contains('echo ok'));
      expect(variable.output, contains('echo ok'));
    });

    test('the option wins over the variable', () async {
      final quiet = await _run(
        ['--quiet', 'ok'],
        const FakeEnvironment(quiet: false, noColor: true),
      );
      final full = await _run(
        ['--no-quiet', 'ok'],
        const FakeEnvironment(quiet: true, noColor: true),
      );

      expect(quiet.output, startsWith('✓ ok ('));
      expect(full.output, contains('echo ok'));
    });

    test('a person gets the full output unless quiet is asked for', () async {
      final full = await _run(['ok'], person);
      final quiet = await _run(
        ['ok'],
        const FakeEnvironment(quiet: true, noColor: true),
      );

      expect(full.output, contains('echo ok'));
      expect(quiet.output, startsWith('✓ ok ('));
    });

    test('a dry run prints every command, also for an agent', () async {
      final run = await _run(['--dry-run', 'ok'], agent);

      expect(run.output, contains('echo ok'));
      expect(run.executor.executions, isEmpty);
    });

    test('an agent gets no menu', () async {
      final run = await _run([], agent);

      expect(run.exitCode, ExitCodes.usage);
      expect(run.errors, contains('No command has been matched.'));
    });

    test('an agent is not asked to confirm a script', () async {
      final run = await _run(['drop'], agent);

      expect(run.exitCode, ExitCodes.usage);
      expect(run.executor.executions, isEmpty);
    });
  });

  test('the update check is skipped for an agent', () {
    expect(shouldCheckForUpdates(const FakeEnvironment()), isTrue);
    expect(
      shouldCheckForUpdates(const FakeEnvironment(isAgent: true)),
      isFalse,
    );
  });
}
