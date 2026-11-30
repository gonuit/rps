import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../../mocks/fake_platform.dart';
import 'package:rps/src/rps.dart';

void main() {
  group('RpsYamlModel', () {
    test('defaults have no scripts', () {
      const data = RpsYamlModel();
      expect(data.scripts, isNull);
    });

    test('fromYaml parses scripts', () {
      final yaml = loadYaml('scripts:\n  test: echo hi\n') as YamlMap;
      final data = RpsYamlModel.fromYaml(yaml);
      expect(data.scripts, isNotNull);
      expect(data.scripts!['test'], equals('echo hi'));
    });

    test('fromYaml parses windows config', () {
      final yaml = loadYaml('windows:\n  interpreter: powershell\n') as YamlMap;
      final data = RpsYamlModel.fromYaml(yaml);
      expect(data.windows.interpreter, equals(WindowsInterpreter.powershell));
    });

    test('fromYaml rejects the removed cmd interpreter', () {
      final yaml = loadYaml('windows:\n  interpreter: cmd\n') as YamlMap;
      expect(
        () => RpsYamlModel.fromYaml(yaml),
        throwsA(isA<RpsConfigException>().having(
          (e) => e.message,
          'message',
          contains('"cmd" interpreter is no longer supported'),
        )),
      );
    });

    test('fromYaml parses linux config', () {
      final yaml = loadYaml('linux:\n  interpreter: zsh\n') as YamlMap;
      final data = RpsYamlModel.fromYaml(yaml);
      expect(data.linux.interpreter, equals(UnixInterpreter.zsh));
    });

    test('fromYaml parses macos config', () {
      final yaml = loadYaml('macos:\n  interpreter: zsh\n') as YamlMap;
      final data = RpsYamlModel.fromYaml(yaml);
      expect(data.macos.interpreter, equals(UnixInterpreter.zsh));
    });

    test('throws on invalid windows interpreter', () {
      final yaml = loadYaml('windows:\n  interpreter: invalid\n') as YamlMap;
      expect(
        () => RpsYamlModel.fromYaml(yaml),
        throwsA(isA<RpsException>()),
      );
    });

    test('throws on invalid unix interpreter', () {
      final yaml = loadYaml('linux:\n  interpreter: invalid\n') as YamlMap;
      expect(
        () => RpsYamlModel.fromYaml(yaml),
        throwsA(isA<RpsException>()),
      );
    });
  });

  group('getInterpreter', () {
    test('returns windows interpreter on windows', () {
      const data = RpsYamlModel(
        windows: WindowsConfigModel(interpreter: WindowsInterpreter.powershell),
      );
      final result = data.getInterpreter(const FakePlatform.windows());
      expect(result, equals(WindowsInterpreter.powershell));
    });

    test('returns macos interpreter on macos', () {
      const data = RpsYamlModel(
        macos: UnixConfigModel(interpreter: UnixInterpreter.zsh),
      );
      final result = data.getInterpreter(const FakePlatform());
      expect(result, equals(UnixInterpreter.zsh));
    });

    test('returns linux interpreter on linux', () {
      const data = RpsYamlModel(
        linux: UnixConfigModel(interpreter: UnixInterpreter.sh),
      );
      final result = data.getInterpreter(const FakePlatform.linux());
      expect(result, equals(UnixInterpreter.sh));
    });

    test('returns null on unsupported platform', () {
      const data = RpsYamlModel();
      const platform = FakePlatform(
        isWindows: false,
        isMacOS: false,
        isLinux: false,
        operatingSystem: 'fuchsia',
      );
      expect(data.getInterpreter(platform), isNull);
    });
  });

  group('WindowsConfigModel', () {
    test('defaults to powershell', () {
      const config = WindowsConfigModel();
      expect(config.interpreter, equals(WindowsInterpreter.powershell));
    });
  });

  group('UnixConfigModel', () {
    test('defaults to bash', () {
      const config = UnixConfigModel();
      expect(config.interpreter, equals(UnixInterpreter.bash));
    });
  });
}
