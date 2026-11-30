import 'dart:io' as io;
import 'package:rps/src/domain/domain.dart';

final _pid = io.pid;

/// Default [FileSystem] backed by `dart:io`.
class SystemFileSystem implements FileSystem {
  /// Creates a [SystemFileSystem].
  const SystemFileSystem();

  @override
  String get currentDirectoryPath => io.Directory.current.path;

  @override
  String createTemporaryDirectory(String prefix) =>
      io.Directory.systemTemp.createTempSync(prefix).path;

  @override
  bool fileExists(String path) => io.File(path).existsSync();

  @override
  bool directoryExists(String path) => io.Directory(path).existsSync();

  @override
  String readFile(String path) => io.File(path).readAsStringSync();

  @override
  void writeFile(String path, String contents) {
    final file = io.File(path);
    file.parent.createSync(recursive: true);
    io.File('$path.$_pid.tmp')
      ..writeAsStringSync(contents, flush: true)
      ..renameSync(path);
  }

  @override
  void appendFile(String path, String contents) =>
      io.File(path).writeAsStringSync(contents, mode: io.FileMode.append);

  @override
  void deleteFile(String path) {
    final file = io.File(path);
    if (file.existsSync()) file.deleteSync();
  }

  @override
  void deleteEmptyDirectory(String path) {
    final directory = io.Directory(path);
    if (directory.existsSync() && directory.listSync().isEmpty) {
      directory.deleteSync();
    }
  }

  @override
  List<String> listDirectoryPaths(String path) {
    return io.Directory(path)
        .listSync()
        .whereType<io.Directory>()
        .map((directory) => directory.path)
        .toList();
  }
}
