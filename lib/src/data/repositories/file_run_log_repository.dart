import 'package:path/path.dart' as p;
import 'package:rps/src/domain/domain.dart';

/// A [RunLogRepository] that writes files to a temporary directory of
/// this run.
class FileRunLogRepository implements RunLogRepository {
  final FileSystem _fs;
  final _names = <String>{};
  String? _directory;

  /// Creates a [FileRunLogRepository].
  FileRunLogRepository({required FileSystem fs}) : _fs = fs;

  @override
  RunLog? open(String name) {
    final String directory;
    try {
      directory = _directory ??= _fs.createTemporaryDirectory('rps-');
    } on Exception {
      return null;
    }
    final slug = name.replaceAll(RegExp('[^A-Za-z0-9_-]+'), '-');
    var file = '$slug.log';
    for (var copy = 2; !_names.add(file); copy++) {
      file = '$slug-$copy.log';
    }
    return _FileRunLog(_fs, p.join(directory, file), onDiscarded: _tidy);
  }

  // A run whose commands all succeed leaves nothing behind.
  void _tidy() {
    final directory = _directory;
    if (directory == null) return;
    try {
      _fs.deleteEmptyDirectory(directory);
      if (!_fs.directoryExists(directory)) _directory = null;
    } on Exception {
      // The temporary directory is cleaned by the system.
    }
  }
}

class _FileRunLog implements RunLog {
  // Lines are written in parts of about this many characters.
  static const _partLength = 64 * 1024;

  final FileSystem _fs;
  final String _path;
  final void Function() _onDiscarded;
  final _pending = StringBuffer();
  var _failed = false;

  _FileRunLog(this._fs, this._path, {required void Function() onDiscarded})
      : _onDiscarded = onDiscarded;

  @override
  void add(String line) {
    _pending.writeln(line);
    if (_pending.length >= _partLength) _write();
  }

  @override
  String? close() {
    _write();
    return _failed ? null : _path;
  }

  @override
  void discard() {
    _pending.clear();
    try {
      _fs.deleteFile(_path);
    } on Exception {
      // The temporary directory is cleaned by the system.
    }
    _onDiscarded();
  }

  void _write() {
    if (_failed || _pending.isEmpty) return;
    try {
      _fs.appendFile(_path, _pending.toString());
    } on Exception {
      _failed = true;
    }
    _pending.clear();
  }
}
