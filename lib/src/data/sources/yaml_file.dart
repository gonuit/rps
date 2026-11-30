import 'package:yaml/yaml.dart';
import 'package:rps/src/domain/domain.dart';

/// Parses [content] of the YAML file at [path], which must hold a map.
///
/// An empty file gives an empty map.
Map<dynamic, dynamic> loadYamlMap(String content, {required String path}) {
  final dynamic parsed;
  try {
    parsed = loadYaml(content);
  } on YamlException catch (err, st) {
    final start = err.span?.start;
    final position = start == null
        ? ''
        : ' (line ${start.line + 1}, column ${start.column + 1})';
    throw RpsConfigException(
      'The $path file is not valid YAML$position: ${err.message}',
      err,
      st,
    );
  }
  if (parsed == null) return const {};
  if (parsed is! Map) {
    throw RpsConfigException(
      'The $path file must contain a map of keys at the top level.',
    );
  }
  return parsed;
}
