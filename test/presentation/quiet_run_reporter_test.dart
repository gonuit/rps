import 'package:rps/src/rps.dart';
import 'package:test/test.dart';

import '../mocks/fake_file_system.dart';

CommandResult _result({
  int exitCode = 0,
  List<String> output = const [],
  int hiddenLines = 0,
  String? log,
}) {
  return CommandResult(
    exitCode: exitCode,
    elapsed: const Duration(milliseconds: 1240),
    output: output,
    hiddenLines: hiddenLines,
    log: log,
  );
}

void main() {
  group('QuietRunReporter', () {
    late StringBuffer out;
    late StringBuffer errors;
    late QuietRunReporter reporter;

    List<String> lines(StringBuffer buffer) =>
        buffer.toString().trimRight().split('\n');

    void start(
      List<String> path,
      String command, {
      RunBranch? branch,
      (int, int)? step,
    }) {
      reporter
        ..scriptStarted(
          path.fold(Context.root(), (context, key) => context.next(key)),
          isHook: false,
          step: step,
          branch: branch,
        )
        ..commandStarted(command, branch: branch);
    }

    setUp(() {
      out = StringBuffer();
      errors = StringBuffer();
      reporter = QuietRunReporter(
        Console(sink: out, ansi: false),
        errors: Console(sink: errors, ansi: false),
      );
    });

    test('prints one line for a command that succeeds', () {
      start(['build', 'apk'], 'flutter build apk');
      reporter.commandFinished(_result());

      expect(lines(out), ['✓ build apk (1.2s)']);
      expect(errors.toString(), isEmpty);
    });

    test('prints the command and its output when it fails', () {
      start(['test'], 'dart test');
      reporter.commandFailed(_result(exitCode: 1, output: ['one', 'two']));

      expect(lines(out), [
        '✗ test (exit 1, 1.2s)',
        r'$ dart test',
        'one',
        'two',
      ]);
    });

    test('says where the lines that are left out can be read', () {
      start(['test'], 'dart test');
      reporter.commandFailed(
        _result(
          exitCode: 1,
          output: ['last'],
          hiddenLines: 7,
          log: '/tmp/rps/test.log',
        ),
      );

      expect(lines(out).sublist(2), [
        '... 7 earlier lines are in /tmp/rps/test.log',
        'last',
      ]);
    });

    test('says that lines are left out when they were not saved', () {
      start(['test'], 'dart test');
      reporter.commandFailed(
        _result(exitCode: 1, output: ['last'], hiddenLines: 7),
      );

      expect(lines(out)[2], '... 7 earlier lines are not shown.');
    });

    test('numbers the steps of a script', () {
      start(['check'], 'dart format .', step: (1, 2));
      reporter.commandFinished(_result());

      expect(lines(out), ['✓ check [1/2] (1.2s)']);
    });

    test('keeps commands that run together apart', () {
      const a = RunBranch(label: 'lint', index: 0, width: 4);
      const b = RunBranch(label: 'ui', index: 1, width: 4);
      reporter.parallelStarted('both', 2);
      start(['lint'], 'dart analyze', branch: a);
      start(['test'], 'dart test', branch: b);
      reporter
        ..commandFinished(_result(), branch: a)
        ..commandFailed(_result(exitCode: 1, output: ['from b']), branch: b)
        ..branchFailed(b, 'failed')
        ..parallelFinished();

      expect(lines(out), [
        '✓ lint (1.2s)',
        '✗ ui: test (exit 1, 1.2s)',
        r'$ dart test',
        'from b',
      ]);
      expect(lines(errors), ['Error! ui: failed']);
    });

    test('names the package in a workspace run', () {
      reporter.packageStarted(
        WorkspacePackage(
          name: 'ui',
          path: '/ws/packages/ui',
          relativePath: 'packages/ui',
          dependencies: const {},
          project: FileProject.load('/ws/packages/ui', fs: FakeFileSystem()),
        ),
      );
      start(['test'], 'dart test');
      reporter
        ..commandFinished(_result())
        ..workspaceFinished('test', 1);

      expect(lines(out), [
        '✓ ui: test (1.2s)',
        '✓ Ran "test" in 1 package(s).',
      ]);
    });
  });
}
