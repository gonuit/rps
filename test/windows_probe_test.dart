@TestOn('windows')
library;

import 'dart:io';

import 'package:test/test.dart';

const pubspec = r'''
name: probe
environment:
  sdk: ^3.3.0
scripts:
  slow: Start-Sleep 60
  par:
    $parallel:
      - Start-Sleep 60
      - Start-Sleep 61
  steps:
    $steps:
      - Start-Sleep 60
      - Write-Output second-step
''';

String script(String dart, String rps, String dir) => '''
Add-Type -Namespace W -Name K -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern bool GenerateConsoleCtrlEvent(uint e, uint g);
[DllImport("kernel32.dll")] public static extern bool SetConsoleCtrlHandler(IntPtr h, bool add);
'@
function Run(\$name, \$argList) {
  \$before = @(Get-Process powershell -ErrorAction SilentlyContinue).Count
  \$p = Start-Process -FilePath '$dart' -ArgumentList (@('$rps') + \$argList) -WorkingDirectory '$dir' -NoNewWindow -PassThru -RedirectStandardOutput "$dir\\\$name.out" -RedirectStandardError "$dir\\\$name.err"
  \$h = \$p.Handle
  Start-Sleep 12
  \$during = @(Get-Process powershell -ErrorAction SilentlyContinue).Count
  [W.K]::SetConsoleCtrlHandler([IntPtr]::Zero, \$true) | Out-Null
  \$sent = [W.K]::GenerateConsoleCtrlEvent(0, 0)
  \$watch = [Diagnostics.Stopwatch]::StartNew()
  \$exited = \$p.WaitForExit(30000)
  \$ms = \$watch.ElapsedMilliseconds
  [W.K]::SetConsoleCtrlHandler([IntPtr]::Zero, \$false) | Out-Null
  Start-Sleep 1
  \$after = @(Get-Process powershell -ErrorAction SilentlyContinue).Count
  "\$name sent=\$sent exited=\$exited afterMs=\$ms code=\$(\$p.ExitCode) powershells before=\$before during=\$during after=\$after" | Add-Content "$dir\\result.txt"
  if (-not \$exited) { taskkill /T /F /PID \$p.Id | Out-Null }
}
Run 'slow' @('slow')
Run 'quiet' @('--quiet', 'slow')
Run 'par' @('par')
Run 'steps' @('steps')
"done" | Add-Content "$dir\\result.txt"
''';

void main() {
  test('probe ctrl-c', () async {
    final dir = Directory.systemTemp.createTempSync('probe');
    File('${dir.path}\\pubspec.yaml').writeAsStringSync(pubspec);
    final rps = '${Directory.current.path}\\bin\\rps.dart';
    File('${dir.path}\\probe.ps1').writeAsStringSync(
      script(Platform.resolvedExecutable, rps, dir.path),
    );
    final result = await Process.run('cmd', [
      '/c', 'start', '/wait', 'powershell', '-ExecutionPolicy', 'Bypass',
      '-File', '${dir.path}\\probe.ps1',
    ]).timeout(const Duration(minutes: 6));
    print('PROBE start exit=${result.exitCode} err=${result.stderr}');
    for (final file in dir.listSync().whereType<File>()) {
      if (file.path.endsWith('.yaml') || file.path.endsWith('.ps1')) continue;
      print('PROBE ${file.uri.pathSegments.last}:\n${file.readAsStringSync().trim()}');
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
}
