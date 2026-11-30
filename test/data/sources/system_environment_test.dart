import 'package:test/test.dart';
import 'package:rps/src/rps.dart';

void main() {
  group('Environment', () {
    test('isCIValue treats set values as CI', () {
      expect(SystemEnvironment.isCIValue('true'), isTrue);
      expect(SystemEnvironment.isCIValue('1'), isTrue);
      expect(SystemEnvironment.isCIValue('woodpecker'), isTrue);
    });

    test('isCIValue treats missing, empty and falsy values as not CI', () {
      expect(SystemEnvironment.isCIValue(null), isFalse);
      expect(SystemEnvironment.isCIValue(''), isFalse);
      expect(SystemEnvironment.isCIValue('false'), isFalse);
      expect(SystemEnvironment.isCIValue('FALSE'), isFalse);
      expect(SystemEnvironment.isCIValue('0'), isFalse);
    });

    test('isAgentIn recognizes the variables set by AI agents', () {
      for (final name in const [
        'AI_AGENT',
        'AGENT',
        'CLAUDECODE',
        'CODEX_CI',
        'CODEX_THREAD_ID',
      ]) {
        expect(SystemEnvironment.isAgentIn({name: '1'}), isTrue, reason: name);
      }
      expect(
        SystemEnvironment.isAgentIn(
          const {'CURSOR_EXTENSION_HOST_ROLE': 'agent-exec'},
        ),
        isTrue,
      );
    });

    test('isAgentIn is false for a person and for switched off variables', () {
      expect(SystemEnvironment.isAgentIn(const {'HOME': '/home/u'}), isFalse);
      expect(SystemEnvironment.isAgentIn(const {'AGENT': '0'}), isFalse);
      expect(SystemEnvironment.isAgentIn(const {'CLAUDECODE': ''}), isFalse);
      expect(
        SystemEnvironment.isAgentIn(
          const {'CURSOR_EXTENSION_HOST_ROLE': 'user'},
        ),
        isFalse,
      );
    });

    test('RPS_AGENT overrides the detection both ways', () {
      expect(
        SystemEnvironment.isAgentIn(
          const {'CLAUDECODE': '1', 'RPS_AGENT': '0'},
        ),
        isFalse,
      );
      expect(SystemEnvironment.isAgentIn(const {'RPS_AGENT': '1'}), isTrue);
    });

    test('a variable of the whole workspace does not mark an agent', () {
      expect(SystemEnvironment.isAgentIn(const {'REPL_ID': 'a1b2'}), isFalse);
    });

    test('switchValue reads on and off and ignores anything else', () {
      for (final on in const ['1', 'true', 'TRUE', 'yes', 'on', ' 1 ']) {
        expect(SystemEnvironment.switchValue(on), isTrue, reason: on);
      }
      for (final off in const ['0', 'false', 'no', 'Off']) {
        expect(SystemEnvironment.switchValue(off), isFalse, reason: off);
      }
      for (final other in const [null, '', ' ', 'maybe', '2']) {
        expect(SystemEnvironment.switchValue(other), isNull);
      }
    });

    test('a mistyped RPS_AGENT leaves the detection as it is', () {
      expect(
        SystemEnvironment.isAgentIn(
          const {'CLAUDECODE': '1', 'RPS_AGENT': 'nope'},
        ),
        isTrue,
      );
    });

    test('isNoColorValue treats any non-empty value as set', () {
      expect(SystemEnvironment.isNoColorValue('1'), isTrue);
      expect(SystemEnvironment.isNoColorValue('false'), isTrue);
      expect(SystemEnvironment.isNoColorValue(''), isFalse);
      expect(SystemEnvironment.isNoColorValue(null), isFalse);
    });

    test('stateDirectoryOf follows the conventions of each system', () {
      String? of(Map<String, String> env,
              {bool windows = false, bool mac = false}) =>
          SystemEnvironment.stateDirectoryOf(env,
              isWindows: windows, isMacOS: mac);

      expect(of({'HOME': '/home/u'}), '/home/u/.config/rps');
      expect(of({'HOME': '/home/u', 'XDG_CONFIG_HOME': '/x'}), '/x/rps');
      expect(
        of({'HOME': '/Users/u'}, mac: true),
        '/Users/u/Library/Application Support/rps',
      );
      expect(of({'APPDATA': r'C:\Users\u\AppData\Roaming'}, windows: true),
          r'C:\Users\u\AppData\Roaming\rps');
      expect(of({}), isNull);
      expect(of({'HOME': ''}, mac: true), isNull);
    });

    test('SystemEnvironment can be constructed', () {
      const env = SystemEnvironment();
      expect(env.isCI, isA<bool>());
    });
  });
}
