import 'dart:async';
import 'dart:io' as io;

import 'package:test/test.dart';
import 'package:rps/src/rps.dart';

void main() {
  group('execute', () {
    final shell = Shell.of(null, const SystemPlatform());

    test('returns 0 for a successful command', () async {
      expect(await runProcess('exit 0', shell: shell), equals(0));
    });

    test('returns the exit code of the command', () async {
      expect(await runProcess('exit 7', shell: shell), equals(7));
    });

    test(
      'returns 128 plus the signal for a killed command',
      () async {
        expect(await runProcess(r'kill -TERM $$', shell: shell), equals(143));
      },
      testOn: '!windows',
    );

    test(
      'uses the given shell',
      () async {
        final code = await runProcess(
          r'test -n "$ZSH_VERSION"',
          shell: const PosixShell('zsh'),
        );
        expect(code, equals(0));
      },
      testOn: 'mac-os',
    );

    test('returns the exit code of a failed program', () async {
      final code = await runProcess(
        '${io.Platform.isWindows ? '& ' : ''}'
        '"${io.Platform.resolvedExecutable}" --no-such-option',
        shell: shell,
        output: CommandOutput(onOutput: (_) {}, onError: (_) {}),
      );
      final expected = await io.Process.run(
        io.Platform.resolvedExecutable,
        ['--no-such-option'],
      );

      expect(expected.exitCode, greaterThan(1));
      expect(code, equals(expected.exitCode));
    });

    test('adds the given environment', () async {
      final code = await runProcess(
        io.Platform.isWindows
            ? r'exit $env:RPS_TEST_CODE'
            : r'exit $RPS_TEST_CODE',
        shell: shell,
        environment: {'RPS_TEST_CODE': '5'},
      );
      expect(code, equals(5));
    });

    test('runs in the given working directory', () async {
      final directory = io.Directory.systemTemp.createTempSync('rps_exec_');
      addTearDown(() => directory.deleteSync(recursive: true));
      const command = 'dart --version > output.txt';
      final code = await runProcess(
        command,
        shell: shell,
        workingDirectory: directory.path,
      );
      expect(code, equals(0));
      expect(io.File('${directory.path}/output.txt').existsSync(), isTrue);
    });

    test('passes the output line by line when asked to', () async {
      final out = <String>[];
      final errors = <String>[];
      final code = await runProcess(
        io.Platform.isWindows
            ? 'Write-Output one; Write-Output two; '
                '[Console]::Error.WriteLine("oops"); exit 2'
            : 'echo one; echo two; echo oops >&2; exit 2',
        shell: shell,
        output: CommandOutput(onOutput: out.add, onError: errors.add),
      );

      expect(code, equals(2));
      expect(out, equals(['one', 'two']));
      expect(errors, equals(['oops']));
    });

    test('passes text outside of ASCII unchanged', () async {
      final out = <String>[];
      final code = await runProcess(
        io.Platform.isWindows ? "Write-Output 'zażółć ✓'" : "echo 'zażółć ✓'",
        shell: shell,
        output: CommandOutput(onOutput: out.add, onError: (_) {}),
      );

      expect(code, equals(0));
      expect(out, equals(['zażółć ✓']));
    });

    test('does not wait after a command whose output has ended', () async {
      final watch = Stopwatch()..start();
      for (var run = 0; run < 3; run++) {
        await runProcess(
          'echo done',
          shell: shell,
          output: CommandOutput(onOutput: (_) {}, onError: (_) {}),
        );
      }

      // Every run used to take a second longer than the command.
      expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
    });

    test('stops the command when it is cancelled', () async {
      final cancel = Completer<void>();
      final out = <String>[];
      final watch = Stopwatch()..start();
      final code = runProcess(
        io.Platform.isWindows
            ? 'Write-Output started; Start-Sleep 60; Write-Output late'
            : 'echo started; sleep 60; echo late',
        shell: shell,
        output: CommandOutput(
          onOutput: (line) {
            out.add(line);
            if (!cancel.isCompleted) cancel.complete();
          },
          onError: (_) {},
          cancelled: cancel.future,
        ),
      );

      expect(await code, isNot(0));
      expect(out, equals(['started']));
      expect(watch.elapsed, lessThan(const Duration(seconds: 30)));
    });

    group('a cancelled command', () {
      Future<(int, int, Duration)> cancelAfterPid(
        String command, {
        Duration stopGrace = const Duration(seconds: 5),
      }) async {
        final cancel = Completer<void>();
        late int pid;
        final watch = Stopwatch()..start();
        final code = await runProcess(
          command,
          shell: shell,
          stopGrace: stopGrace,
          output: CommandOutput(
            onOutput: (line) {
              pid = int.parse(line);
              cancel.complete();
            },
            onError: (_) {},
            cancelled: cancel.future,
          ),
        );
        return (code, pid, watch.elapsed);
      }

      Future<bool> isRunning(int pid) async =>
          (await listProcesses()).any((entry) => entry.pid == pid);

      test('takes down what its programs started', () async {
        final (_, pid, elapsed) = await cancelAfterPid(
          "sh -c 'sleep 60 & echo \$!; wait' & wait",
        );

        expect(await isRunning(pid), isFalse);
        expect(elapsed, lessThan(const Duration(seconds: 4)));
      });

      test('is killed when it does not end in time', () async {
        final (code, _, elapsed) = await cancelAfterPid(
          r"trap '' TERM; echo $$; sleep 60",
          stopGrace: const Duration(milliseconds: 300),
        );

        expect(code, equals(137));
        expect(elapsed, lessThan(const Duration(seconds: 10)));
      });

      test('leaves nothing behind that ignores the request', () async {
        final (_, pid, _) = await cancelAfterPid(
          "sh -c 'trap \"\" TERM; sleep 60' & echo \$!; wait",
          stopGrace: const Duration(milliseconds: 300),
        );

        expect(await isRunning(pid), isFalse);
      });
    }, testOn: '!windows');

    test('fails when the interpreter cannot be started', () {
      expect(
        () => runProcess(
          'exit 0',
          shell: const PosixShell('rps-no-such-interpreter'),
        ),
        throwsA(isA<RpsException>().having(
          (e) => e.message,
          'message',
          contains('Cannot start the "rps-no-such-interpreter" interpreter'),
        )),
      );
    });
  });
}
