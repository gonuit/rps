import 'package:path/path.dart' as p;
import 'package:rps/src/domain/domain.dart';

/// A [RunLogRepository] that writes files to the temporary directory.
class FileRunLogRepository implements RunLogRepository {
  final FileSystem _fs;
  final Clock _clock;

  /// Creates a [FileRunLogRepository].
  const FileRunLogRepository({required FileSystem fs, required Clock clock})
      : _fs = fs,
        _clock = clock;

  @override
  String? save(String name, List<String> lines) {
    final time = _clock.now().toUtc().toIso8601String();
    final stamp = time.replaceAll(RegExp('[^0-9]'), '').substring(0, 14);
    final slug = name.replaceAll(RegExp('[^A-Za-z0-9_-]+'), '-');
    final path = p.join(_fs.temporaryDirectoryPath, 'rps', '$stamp-$slug.log');
    try {
      _fs.writeFile(path, [...lines, ''].join('\n'));
      return path;
    } catch (_) {
      return null;
    }
  }
}
