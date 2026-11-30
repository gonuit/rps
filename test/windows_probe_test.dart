@TestOn('windows')
library;

import 'dart:io';

import 'package:test/test.dart';

const inner = r'''
import 'dart:convert';
import 'dart:io';

Future<String> ps(String command) async {
  final process = await Process.start('powershell', ['-Command', command]);
  await process.stdin.close();
  final out = await process.stdout.fold<List<int>>([], (a, b) => a..addAll(b));
  await process.stderr.drain<void>();
  await process.exitCode;
  return out.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
}

Future<void> main(List<String> args) async {
  final log = File(args[0]).openWrite();
  log.writeln('hasTerminal stdout=${stdout.hasTerminal} stdin=${stdin.hasTerminal}');
  final chcp = await Process.run('cmd', ['/c', 'chcp']);
  log.writeln('chcp inside dart: ${chcp.stdout}'.trim());
  log.writeln('plain  : ${await ps("Write-Output 'zażółć'")}');
  log.writeln('cp     : ${await ps("[Console]::OutputEncoding.CodePage")}');
  log.writeln('prefix : ${await ps("[Console]::OutputEncoding = [Text.Encoding]::UTF8; Write-Output 'zażółć'")}');
  final chcp2 = await Process.run('cmd', ['/c', 'chcp']);
  log.writeln('chcp inside dart after prefix: ${chcp2.stdout}'.trim());
  await log.close();
}
''';

void main() {
  test('probe console', () async {
    final dir = Directory.systemTemp.createTempSync('probe');
    File('${dir.path}\\inner.dart').writeAsStringSync(inner);
    final dart = Platform.resolvedExecutable;
    File('${dir.path}\\probe.cmd').writeAsStringSync([
      '@echo off',
      'chcp > "${dir.path}\\before.txt"',
      '"$dart" "${dir.path}\\inner.dart" "${dir.path}\\dart.txt"',
      'chcp > "${dir.path}\\after_dart.txt"',
      'powershell -Command "[Console]::OutputEncoding = [Text.Encoding]::UTF8; Write-Output x" > "${dir.path}\\ps.txt"',
      'chcp > "${dir.path}\\after_ps.txt"',
      '',
    ].join('\r\n'));
    final result = await Process.run(
      'cmd',
      ['/c', 'start', '/wait', 'cmd', '/c', '${dir.path}\\probe.cmd'],
    ).timeout(const Duration(minutes: 2));
    print('PROBE start exit=${result.exitCode} err=${result.stderr}');
    for (final name in ['before', 'dart', 'after_dart', 'after_ps']) {
      final file = File('${dir.path}\\$name.txt');
      print('PROBE $name: ${file.existsSync() ? file.readAsStringSync().trim() : 'MISSING'}');
    }
    // The same without a console of its own.
    final direct = await Process.run(dart, ['${dir.path}\\inner.dart', '${dir.path}\\direct.txt']);
    print('PROBE direct exit=${direct.exitCode} ${direct.stderr}');
    print('PROBE direct: ${File('${dir.path}\\direct.txt').readAsStringSync().trim()}');
  }, timeout: const Timeout(Duration(minutes: 4)));
}
