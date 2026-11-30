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
  String get temporaryDirectoryPath => io.Directory.systemTemp.path;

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
  List<String> listDirectoryPaths(String path) {
    return io.Directory(path)
        .listSync()
        .whereType<io.Directory>()
        .map((directory) => directory.path)
        .toList();
  }
}
