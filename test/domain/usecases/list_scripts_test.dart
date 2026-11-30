import 'package:test/test.dart';

import '../../mocks/fake_platform.dart';
import '../../mocks/fake_script_source.dart';
import 'package:rps/src/rps.dart';

const _simpleScripts = r'''
name: test
version: 1.0.0
scripts:
  echo: echo hello
  nested:
    child: echo nested
  with-desc:
    $script: echo desc
    $description: A described command
  platform-script:
    $script:
      $macos: echo mac
      $linux: echo linux
      $windows: echo win
      $default: echo default
    $description: Platform specific
  platform-no-match:
    $script:
      $android: echo android
    $description: No platform match
  invalid-value: 123
''';

void main() {
  group('ScriptsParser.listScripts', () {
    test('lists simple commands', () {
      final parser = ScriptsParser(
        source: FakeScriptSource(_simpleScripts),
        platform: const FakePlatform(),
      );
      final commands = parser.listScripts();
      final names = commands.map((c) => c.path).toList();

      expect(names, contains('echo'));
      expect(names, contains('nested child'));
    });

    test('lists described commands', () {
      final parser = ScriptsParser(
        source: FakeScriptSource(_simpleScripts),
        platform: const FakePlatform(),
      );
      final commands = parser.listScripts();
      final desc = commands.firstWhere((c) => c.path == 'with-desc');

      expect(desc.description, equals('A described command'));
    });

    test('resolves platform-specific \$script map for macos', () {
      final parser = ScriptsParser(
        source: FakeScriptSource(_simpleScripts),
        platform: const FakePlatform(),
      );
      final commands = parser.listScripts();
      final cmd = commands.firstWhere((c) => c.path == 'platform-script');

      expect(cmd.command, equals('echo mac'));
    });

    test('resolves platform-specific \$script map for linux', () {
      final parser = ScriptsParser(
        source: FakeScriptSource(_simpleScripts),
        platform: const FakePlatform.linux(),
      );
      final commands = parser.listScripts();
      final cmd = commands.firstWhere((c) => c.path == 'platform-script');

      expect(cmd.command, equals('echo linux'));
    });

    test('resolves platform-specific \$script map for windows', () {
      final parser = ScriptsParser(
        source: FakeScriptSource(_simpleScripts),
        platform: const FakePlatform.windows(),
      );
      final commands = parser.listScripts();
      final cmd = commands.firstWhere((c) => c.path == 'platform-script');

      expect(cmd.command, equals('echo win'));
    });

    test('falls back to \$default when platform not matched', () {
      final parser = ScriptsParser(
        source: FakeScriptSource(_simpleScripts),
        platform: const FakePlatform(
          isWindows: false,
          isMacOS: false,
          isLinux: false,
          operatingSystem: 'fuchsia',
        ),
      );
      final commands = parser.listScripts();
      final cmd = commands.firstWhere((c) => c.path == 'platform-script');

      expect(cmd.command, equals('echo default'));
    });

    test('reports error when no platform key matches and no default', () {
      final parser = ScriptsParser(
        source: FakeScriptSource(_simpleScripts),
        platform: const FakePlatform(),
      );
      final commands = parser.listScripts();
      final cmd = commands.firstWhere((c) => c.path == 'platform-no-match');

      expect(cmd.errors, isNotEmpty);
    });

    test('reports error for invalid value types', () {
      final parser = ScriptsParser(
        source: FakeScriptSource(_simpleScripts),
        platform: const FakePlatform(),
      );
      final commands = parser.listScripts();
      final cmd = commands.firstWhere((c) => c.path == 'invalid-value');

      expect(cmd.errors, isNotEmpty);
    });
  });
}
