import 'package:rps/src/domain/domain.dart';

/// The content of the `rps.yaml` file.
class RpsYamlModel {
  /// The raw scripts map, or null if none defined.
  final Map<dynamic, dynamic>? scripts;

  /// Windows-specific interpreter configuration.
  final WindowsConfigModel windows;

  /// Linux-specific interpreter configuration.
  final UnixConfigModel linux;

  /// macOS-specific interpreter configuration.
  final UnixConfigModel macos;

  /// Creates an [RpsYamlModel].
  const RpsYamlModel({
    this.scripts,
    this.windows = const WindowsConfigModel(),
    this.linux = const UnixConfigModel(),
    this.macos = const UnixConfigModel(),
  });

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

  /// Parses an [RpsYamlModel] from the YAML map of the file at [path].
  factory RpsYamlModel.fromYaml(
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
    return RpsYamlModel(
      scripts: scripts == null ? null : Map.unmodifiable(scripts),
      windows: windows == null
          ? const WindowsConfigModel()
          : WindowsConfigModel.fromYaml(windows),
      linux: linux == null
          ? const UnixConfigModel()
          : UnixConfigModel.fromYaml(linux),
      macos: macos == null
          ? const UnixConfigModel()
          : UnixConfigModel.fromYaml(macos),
    );
  }
}

/// Windows interpreter configuration.
class WindowsConfigModel {
  /// The interpreter to use on Windows.
  final WindowsInterpreter interpreter;

  /// Creates a [WindowsConfigModel] with the given [interpreter].
  const WindowsConfigModel({
    this.interpreter = WindowsInterpreter.powershell,
  });

  /// Parses a [WindowsConfigModel] from a YAML map.
  factory WindowsConfigModel.fromYaml(Map<dynamic, dynamic> json) {
    if (json['interpreter'] == 'cmd') {
      throw RpsConfigException(
        'The "cmd" interpreter is no longer supported. '
        'Remove the "interpreter" key from the "windows" section '
        'to run scripts with PowerShell.',
      );
    }
    return WindowsConfigModel(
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
class UnixConfigModel {
  /// The interpreter to use on Linux/macOS.
  final UnixInterpreter interpreter;

  /// Creates a [UnixConfigModel] with the given [interpreter].
  const UnixConfigModel({
    this.interpreter = UnixInterpreter.bash,
  });

  /// Parses a [UnixConfigModel] from a YAML map.
  factory UnixConfigModel.fromYaml(Map<dynamic, dynamic> json) =>
      UnixConfigModel(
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
