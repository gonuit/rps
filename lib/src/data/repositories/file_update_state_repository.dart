import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:rps/src/data/data.dart';
import 'package:rps/src/domain/domain.dart';

/// An [UpdateStateRepository] that keeps the state in a JSON file.
class FileUpdateStateRepository implements UpdateStateRepository {
  /// The name of the file that holds the state.
  static const filename = 'update_check.json';

  final String _filePath;
  final FileSystem _fs;
  UpdateState? _state;

  /// Creates a repository that keeps its file in [directoryPath].
  FileUpdateStateRepository(String directoryPath, {required FileSystem fs})
      : _filePath = p.join(directoryPath, filename),
        _fs = fs;

  @override
  UpdateState read() => _state ??= _load();

  UpdateState _load() {
    if (!_fs.fileExists(_filePath)) return const UpdateState.initial();
    try {
      return UpdateStateModel.fromJson(jsonDecode(_fs.readFile(_filePath)));
    } catch (_) {
      // A damaged file is replaced on the next write.
      return const UpdateState.initial();
    }
  }

  @override
  void write(UpdateState state) {
    _fs.writeFile(
      _filePath,
      const JsonEncoder.withIndent('  ')
          .convert(UpdateStateModel.of(state).toJson()),
    );
    _state = state;
  }
}
