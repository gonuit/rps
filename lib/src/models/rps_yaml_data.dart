import 'package:rps/src/rps.dart';
import 'package:rps/src/models/interpreter.dart';

/// Parsed data from the rps.yaml configuration file.
class RpsYamlData {
  /// The raw scripts map, or null if none defined.
  final Map<dynamic, dynamic>? scripts;

  /// Windows-specific interpreter configuration.
  final WindowsConfig windows;

  /// Linux-specific interpreter configuration.
  final UnixConfig linux;

  /// macOS-specific interpreter configuration.
  final UnixConfig macos;

  /// Creates an [RpsYamlData].
  const RpsYamlData({
    this.scripts,
    this.windows = const WindowsConfig(),
    this.linux = const UnixConfig(),
    this.macos = const UnixConfig(),
  });

  static const _keys = {'scripts', 'windows', 'linux', 'macos'};

  static void _checkKeys(
    Map<dynamic, dynamic> map,
    Set<String> known,
    String where,
  ) {
    for (final key in map.keys) {
      if (known.contains(key)) continue;
      throw RpsConfigException(
        'Unknown key "$key" $where. '
        'Supported keys: ${known.map((key) => '"$key"').join(', ')}.',
      );
    }
  }

  /// Parses an [RpsYamlData] from the YAML map of the file at [path].
  factory RpsYamlData.fromYaml(
    Map<dynamic, dynamic> yaml, {
    String path = 'rps.yaml',
  }) {
    Map<dynamic, dynamic>? map(String key) {
      final value = yaml[key];
      if (value == null || value is Map) return value as Map?;
      throw RpsConfigException('The "$key" key in $path must be a map.');
    }

    _checkKeys(yaml, _keys, 'in $path');
    final scripts = map('scripts');
    final windows = map('windows');
    final linux = map('linux');
    final macos = map('macos');
    for (final (key, platform) in [
      ('windows', windows),
      ('linux', linux),
      ('macos', macos),
    ]) {
      if (platform == null) continue;
      _checkKeys(platform, const {'interpreter'}, 'under "$key" in $path');
    }
    return RpsYamlData(
      scripts: scripts == null ? null : Map.unmodifiable(scripts),
      windows: windows == null
          ? const WindowsConfig()
          : WindowsConfig.fromYaml(windows),
      linux: linux == null ? const UnixConfig() : UnixConfig.fromYaml(linux),
      macos: macos == null ? const UnixConfig() : UnixConfig.fromYaml(macos),
    );
  }
}

/// Windows interpreter configuration.
class WindowsConfig {
  /// The interpreter to use on Windows.
  final WindowsInterpreter interpreter;

  /// Creates a [WindowsConfig] with the given [interpreter].
  const WindowsConfig({
    this.interpreter = WindowsInterpreter.powershell,
  });

  /// Parses a [WindowsConfig] from a YAML map.
  factory WindowsConfig.fromYaml(Map<dynamic, dynamic> json) {
    if (json['interpreter'] == 'cmd') {
      throw RpsConfigException(
        'The "cmd" interpreter is no longer supported. '
        'Remove the "interpreter" key from the "windows" section '
        'to run scripts with PowerShell.',
      );
    }
    return WindowsConfig(
      interpreter: json['interpreter'] == null
          ? WindowsInterpreter.powershell
          : WindowsInterpreter.values.firstWhere(
              (i) => i.value == json['interpreter'],
              orElse: () => throw RpsConfigException(
                'Provided Windows interpreter (${json['interpreter']}) '
                'is not supported. '
                'Supported values are: '
                '${WindowsInterpreter.values.map((i) => '"${i.name}"').join(', ')}.',
              ),
            ),
    );
  }
}

/// Unix interpreter configuration.
class UnixConfig {
  /// The interpreter to use on Linux/macOS.
  final UnixInterpreter interpreter;

  /// Creates a [UnixConfig] with the given [interpreter].
  const UnixConfig({
    this.interpreter = UnixInterpreter.bash,
  });

  /// Parses a [UnixConfig] from a YAML map.
  factory UnixConfig.fromYaml(Map<dynamic, dynamic> json) => UnixConfig(
        interpreter: json['interpreter'] == null
            ? UnixInterpreter.bash
            : UnixInterpreter.values.firstWhere(
                (i) => i.value == json['interpreter'],
                orElse: () => throw RpsConfigException(
                  'Provided Unix interpreter (${json['interpreter']}) is not '
                  'supported. '
                  'Supported values are: '
                  '${UnixInterpreter.values.map((i) => '"${i.name}"').join(', ')}.',
                ),
              ),
      );
}

/// Extension to resolve the platform-appropriate interpreter.
extension GetInterpreter on RpsYamlData {
  /// Returns the interpreter for the given [platform], or null if unsupported.
  Interpreter? getInterpreter(Platform platform) {
    if (platform.isWindows) {
      return windows.interpreter;
    } else if (platform.isMacOS) {
      return macos.interpreter;
    } else if (platform.isLinux) {
      return linux.interpreter;
    } else {
      return null;
    }
  }
}
