import 'package:path/path.dart' as p;
import 'package:rps/src/data/data.dart';
import 'package:rps/src/domain/domain.dart';

/// A [ScriptsSource] that reads scripts from `pubspec.yaml`.
class Pubspec implements ScriptsSource {
  /// The expected filename.
  static const filename = 'pubspec.yaml';

  /// The parsed YAML content.
  final Map parsed;

  Pubspec._(this.parsed);

  /// The path of the pubspec.yaml file in [directoryPath].
  static String path(String directoryPath) => p.join(directoryPath, filename);

  /// Loads and parses the pubspec.yaml from [directoryPath].
  factory Pubspec.load(
    String directoryPath, {
    required FileSystem fs,
  }) {
    final path = Pubspec.path(directoryPath);
    if (!fs.fileExists(path)) {
      throw RpsConfigException(
          'Cannot find the $filename file in $directoryPath.');
    }
    return Pubspec._(
      Map.unmodifiable(loadYamlMap(fs.readFile(path), path: path)),
    );
  }

  @override
  Object getScripts() {
    final Object? scripts = parsed['scripts'];
    if (scripts == null) {
      throw RpsConfigException(
          'Missing "scripts" field in the $filename file.');
    }
    return scripts;
  }
}
