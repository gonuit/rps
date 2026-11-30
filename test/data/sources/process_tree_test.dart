import 'dart:io' as io;

import 'package:test/test.dart';
import 'package:rps/src/rps.dart';

void main() {
  ProcessEntry entry(int pid, int parent, [String started = 's']) =>
      ProcessEntry(pid: pid, parent: parent, started: started);

  group('parseProcessList', () {
    test('reads the id, the parent and the start of every process', () {
      final entries = parseProcessList(
        '    1     0 Ss   Tue Nov  3 17:12:04 2026    \n'
        '  237 53284 R    Wed Nov 25 00:40:04 2026    \n',
      );

      expect(entries.map((e) => (e.pid, e.parent, e.started)), [
        (1, 0, 'Tue Nov 3 17:12:04 2026'),
        (237, 53284, 'Wed Nov 25 00:40:04 2026'),
      ]);
    });

    test('leaves out ended processes and lines it cannot read', () {
      final entries = parseProcessList(
        '  10     1 Z    Wed Nov 25 00:40:04 2026\n'
        'garbage\n'
        '\n'
        '  11     1 S    Wed Nov 25 00:40:04 2026\n',
      );

      expect(entries.map((e) => e.pid), [11]);
    });
  });

  group('parseProcessStat', () {
    const rest = '1 1 0 -1 4194560 100 0 0 0 1 2 0 0 20 0 1 0';

    test('reads the parent and the start', () {
      final entry = parseProcessStat(42, '42 (bash) S 7 $rest 8812 1000 5');

      expect((entry!.pid, entry.parent, entry.started), (42, 7, '8812'));
    });

    test('reads a program name with spaces and parentheses', () {
      final entry = parseProcessStat(42, '42 (a) b (c) R 7 $rest 8812 1000 5');

      expect((entry!.parent, entry.started), (7, '8812'));
    });

    test('gives nothing for an ended process or a short line', () {
      expect(parseProcessStat(42, '42 (bash) Z 7 $rest 8812 1000'), isNull);
      expect(parseProcessStat(42, '42 (bash) S 7'), isNull);
    });
  });

  group('descendantsOf', () {
    test('returns the children and their children', () {
      final all = [entry(1, 0), entry(2, 1), entry(3, 2), entry(4, 1)];

      expect(descendantsOf(2, all).map((e) => e.pid), [3]);
      expect(
          descendantsOf(1, all).map((e) => e.pid), unorderedEquals([2, 3, 4]));
      expect(descendantsOf(3, all), isEmpty);
    });

    test('ends on a list in which processes start each other', () {
      final all = [entry(2, 3), entry(3, 2)];

      expect(descendantsOf(2, all).map((e) => e.pid), [3]);
    });
  });

  test('a process is the same only with the same start', () {
    expect(entry(5, 1, 'a'), equals(entry(5, 9, 'a')));
    expect(entry(5, 1, 'a'), isNot(equals(entry(5, 1, 'b'))));
  });

  test(
    'listProcesses lists this process and what it starts',
    () async {
      final child = await io.Process.start('sleep', ['30']);
      addTearDown(child.kill);

      final all = await listProcesses();

      expect(all.map((e) => e.pid), contains(io.pid));
      expect(descendantsOf(io.pid, all).map((e) => e.pid), contains(child.pid));
    },
    testOn: '!windows',
  );
}
