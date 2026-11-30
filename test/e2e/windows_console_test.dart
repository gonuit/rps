@TestOn('windows')
library;

import 'dart:io';

import 'package:test/test.dart';

// Ctrl-C can be sent only to the programs of a console, so the scenarios
// run in a console of their own, started by a PowerShell script.

const _pubspec = r'''
name: console_test
environment:
  sdk: ^3.3.0
scripts:
  slow: "'rps-console-test' > started1.txt; Start-Sleep 120"
  together:
    $parallel:
      - "'rps-console-test' > started1.txt; Start-Sleep 120"
      - "'rps-console-test' > started2.txt; Start-Sleep 120"
''';

String _harness({
  required String dart,
  required String rps,
  required String directory,
}) =>
    '''
\$env:RPS_NO_UPDATE_CHECK = '1'
\$env:RPS_AGENT = '0'
\$env:RPS_QUIET = ''
Add-Type -Namespace Rps -Name Console -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern bool GenerateConsoleCtrlEvent(uint ctrlEvent, uint processGroup);
[DllImport("kernel32.dll")] public static extern bool SetConsoleCtrlHandler(IntPtr handler, bool add);
'@

function Interrupt(\$name, \$arguments, \$markers) {
  \$process = Start-Process -FilePath '$dart' -ArgumentList (@('$rps') + \$arguments) `
    -WorkingDirectory '$directory' -NoNewWindow -PassThru `
    -RedirectStandardOutput '$directory\\out.txt' -RedirectStandardError '$directory\\err.txt'
  \$handle = \$process.Handle
  \$paths = \$markers | ForEach-Object { Join-Path '$directory' \$_ }
  for (\$i = 0; \$i -lt 600; \$i++) {
    if (@(\$paths | Where-Object { -not (Test-Path \$_) }).Count -eq 0) { break }
    Start-Sleep -Milliseconds 200
  }
  \$started = @(\$paths | Where-Object { Test-Path \$_ }).Count
  # This script must survive the Ctrl-C it sends to its console.
  [Rps.Console]::SetConsoleCtrlHandler([IntPtr]::Zero, \$true) | Out-Null
  [Rps.Console]::GenerateConsoleCtrlEvent(0, 0) | Out-Null
  \$exited = \$process.WaitForExit(30000)
  [Rps.Console]::SetConsoleCtrlHandler([IntPtr]::Zero, \$false) | Out-Null
  \$left = @(Get-CimInstance Win32_Process | Where-Object {
    \$_.ProcessId -ne \$PID -and \$_.CommandLine -like '*rps-console-test*'
  }).Count
  "\$name started=\$started exited=\$exited code=\$(\$process.ExitCode) left=\$left" |
    Add-Content '$directory\\result.txt'
  if (-not \$exited) { taskkill /T /F /PID \$process.Id | Out-Null }
  \$paths | Remove-Item -ErrorAction SilentlyContinue
}

Interrupt 'terminal' @('slow') @('started1.txt')
Interrupt 'quiet' @('--quiet', 'slow') @('started1.txt')
Interrupt 'parallel' @('together') @('started1.txt', 'started2.txt')
''';

void main() {
  test(
    'Ctrl-C stops the script and what it started, with exit code 130',
    () async {
      final directory = Directory.systemTemp.createTempSync('rps_console_');
      addTearDown(() => directory.deleteSync(recursive: true));
      File('${directory.path}\\pubspec.yaml').writeAsStringSync(_pubspec);
      File('${directory.path}\\harness.ps1').writeAsStringSync(_harness(
        dart: Platform.resolvedExecutable,
        rps: '${Directory.current.path}\\bin\\rps.dart',
        directory: directory.path,
      ));

      await Process.run('cmd', [
        '/c',
        'start',
        '/wait',
        'powershell',
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        '${directory.path}\\harness.ps1',
      ]);

      final result = File('${directory.path}\\result.txt');
      expect(result.existsSync(), isTrue, reason: 'the harness did not run');
      expect(result.readAsLinesSync(), [
        'terminal started=1 exited=True code=130 left=0',
        'quiet started=1 exited=True code=130 left=0',
        'parallel started=2 exited=True code=130 left=0',
      ]);
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
