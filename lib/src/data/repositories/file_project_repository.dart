import 'package:rps/src/data/data.dart';
import 'package:rps/src/domain/domain.dart';

/// A [ProjectRepository] that reads `rps.yaml` and `pubspec.yaml`.
class FileProjectRepository implements ProjectRepository {
  final FileSystem _fs;

  /// Creates a [FileProjectRepository].
  const FileProjectRepository(FileSystem fs) : _fs = fs;

  @override
  Project load(String directory) => FileProject.load(directory, fs: _fs);
}

/// A [Project] defined by the files in its directory.
class FileProject implements Project {
  @override
  final String directory;

  final FileSystem _fs;
  final RpsYaml? _rpsYaml;
  Pubspec? _pubspec;

  /// Reads the setup of the project in [directory].
  ///
  /// Pass [pubspec] when the `pubspec.yaml` of the project is already loaded.
  FileProject.load(this.directory, {required FileSystem fs, Pubspec? pubspec})
      : _fs = fs,
        _pubspec = pubspec,
        _rpsYaml = RpsYaml.exists(directory, fs: fs)
            ? RpsYaml.load(directory, fs: fs)
            : null;

  @override
  Shell shell(Platform platform) {
    final config = _rpsYaml?.data ?? const RpsYamlModel();
    return Shell.of(config.getInterpreter(platform), platform);
  }

  // `rps.yaml` when it has scripts, `pubspec.yaml` otherwise.
  @override
  ScriptsSource get scripts {
    final rpsYaml = _rpsYaml;
    if (rpsYaml != null && rpsYaml.hasScripts) return rpsYaml;
    return _pubspec ??= Pubspec.load(directory, fs: _fs);
  }

  @override
  bool get hasScripts {
    final rpsYaml = _rpsYaml;
    if (rpsYaml != null && rpsYaml.hasScripts) return true;
    if (!_fs.fileExists(Pubspec.path(directory))) return false;
    final pubspec = _pubspec ??= Pubspec.load(directory, fs: _fs);
    return pubspec.parsed['scripts'] != null;
  }
}
