import 'package:path/path.dart' as p;
import 'package:rps/rps.dart';
import 'package:rps/src/utils/yaml_file.dart';

/// A [ScriptsSource] that reads scripts from `pubspec.yaml`.
class Pubspec implements ScriptsSource {
  /// The expected filename.
  static const filename = 'pubspec.yaml';

  /// The directory path containing the pubspec file.
  final String directoryPath;

  /// The parsed YAML content.
  final Map parsed;

  Pubspec._(this.directoryPath, this.parsed);

  /// Loads and parses the pubspec.yaml from [directoryPath].
  factory Pubspec.load(
    String directoryPath, {
    required FileSystem fs,
  }) {
    final path = p.join(directoryPath, filename);
    if (!fs.fileExists(path)) {
      throw RpsConfigException(
          'Cannot find the $filename file in $directoryPath.');
    }
    return Pubspec._(
      directoryPath,
      Map.unmodifiable(loadYamlMap(fs.readFile(path), path: path)),
    );
  }

  /// The package version from pubspec.yaml.
  String get packageVersion => parsed['version']!;

  /// The package name from pubspec.yaml.
  String get packageName => parsed['name']!;

  @override
  dynamic getScripts() {
    dynamic scripts = parsed['scripts'];
    if (scripts == null) {
      throw RpsConfigException(
          'Missing "scripts" field in the $filename file.');
    }
    return scripts;
  }
}
