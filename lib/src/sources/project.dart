import 'package:rps/src/rps.dart';
import 'package:rps/src/models/rps_yaml_data.dart';

/// The rps setup of the project in a directory.
class Project {
  /// The directory of the project.
  final String directory;

  final FileSystem _fs;
  final RpsYaml? _rpsYaml;
  Pubspec? _pubspec;

  /// Reads the setup of the project in [directory].
  ///
  /// Pass [pubspec] when the `pubspec.yaml` of the project is already loaded.
  Project.load(this.directory, {required FileSystem fs, Pubspec? pubspec})
      : _fs = fs,
        _pubspec = pubspec,
        _rpsYaml = RpsYaml.exists(directory, fs: fs)
            ? RpsYaml.load(directory, fs: fs)
            : null;

  /// The shell that runs the scripts of the project on [platform].
  Shell shell(Platform platform) {
    final config = _rpsYaml?.data ?? const RpsYamlData();
    return Shell.of(config.getInterpreter(platform), platform);
  }

  /// Where the scripts are defined: `rps.yaml` when it has scripts,
  /// `pubspec.yaml` otherwise.
  ScriptsSource get scripts {
    final rpsYaml = _rpsYaml;
    if (rpsYaml != null && rpsYaml.hasScripts) return rpsYaml;
    return _pubspec ??= Pubspec.load(directory, fs: _fs);
  }

  /// Whether the project defines any scripts.
  bool get hasScripts {
    final rpsYaml = _rpsYaml;
    if (rpsYaml != null && rpsYaml.hasScripts) return true;
    if (!_fs.fileExists(Pubspec.path(directory))) return false;
    final pubspec = _pubspec ??= Pubspec.load(directory, fs: _fs);
    return pubspec.parsed['scripts'] != null;
  }
}
