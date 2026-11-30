@TestOn('windows')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

Future<void> probe(String name, String command) async {
  final process = await Process.start('powershell', ['-Command', command]);
  await process.stdin.close();
  final out = await process.stdout.fold<List<int>>([], (a, b) => a..addAll(b));
  final err = await process.stderr.fold<List<int>>([], (a, b) => a..addAll(b));
  final code = await process.exitCode;
  print('PROBE $name code=$code');
  print('  out hex: ${out.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
  print('  out utf8: ${utf8.decode(out, allowMalformed: true).trim()}');
  print('  err: ${utf8.decode(err, allowMalformed: true).trim()}');
}

void main() {
  test('probe', () async {
    const word = 'zażółć';
    print('PROBE expected utf8 hex: ${utf8.encode(word).map((b) => b.toRadixString(16)).join(' ')}');
    print('PROBE systemEncoding=${systemEncoding.name} stdout.encoding=${stdout.encoding.name}');
    await probe('codepages', '[Console]::OutputEncoding.CodePage; [Console]::InputEncoding.CodePage; [Text.Encoding]::Default.CodePage; \$PSVersionTable.PSVersion.ToString(); chcp');
    await probe('write-output', "Write-Output '$word'");
    await probe('write-host', "Write-Host '$word'");
    await probe('native node', 'node -e "console.log(\'$word\')"');
    await probe('native dart', '& "${Platform.resolvedExecutable}" --version');
    await probe('utf8 prefix write-output', "[Console]::OutputEncoding = [Text.Encoding]::UTF8; Write-Output '$word'");
    await probe('utf8 prefix native node', '[Console]::OutputEncoding = [Text.Encoding]::UTF8; node -e "console.log(\'$word\')"');
    await probe('after prefix codepage in new process', '[Console]::OutputEncoding.CodePage');
    await probe('error stream', "Write-Error '$word'");
    await probe('argument roundtrip', "node -e \"console.log(process.argv[1])\" '$word'");
  });
}
