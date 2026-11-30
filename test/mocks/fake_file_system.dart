import 'dart:io' show FileSystemException;
import 'package:rps/src/rps.dart';

class FakeFileSystem implements FileSystem {
  final Map<String, String> files;
  final Map<String, List<String>> directories;
  final String _currentDirectoryPath;
  final List<String> writtenFiles = [];

  /// Makes every write fail, as on a read-only disk.
  final bool readOnly;

  FakeFileSystem({
    Map<String, String>? files,
    Map<String, List<String>>? directories,
    String currentDirectoryPath = '/project',
    this.readOnly = false,
  })  : files = {
          for (final entry in (files ?? {}).entries)
            _normalize(entry.key): entry.value,
        },
        directories = directories ?? {},
        _currentDirectoryPath = currentDirectoryPath;

  static String _normalize(String path) => path.replaceAll(r'\', '/');

  @override
  String get currentDirectoryPath => _currentDirectoryPath;

  @override
  String createTemporaryDirectory(String prefix) {
    if (readOnly) throw const FileSystemException('Read-only file system');
    return '/tmp/${prefix}1';
  }

  @override
  bool fileExists(String path) => files.containsKey(_normalize(path));

  @override
  bool directoryExists(String path) =>
      directories.containsKey(_normalize(path)) ||
      files.keys.any((file) => file.startsWith('${_normalize(path)}/'));

  @override
  List<String> listDirectoryPaths(String path) {
    final prefix = '${_normalize(path)}/';
    return {
      for (final file in files.keys)
        if (file.startsWith(prefix) &&
            file.substring(prefix.length).contains('/'))
          prefix + file.substring(prefix.length).split('/').first,
    }.toList();
  }

  @override
  String readFile(String path) {
    final content = files[_normalize(path)];
    if (content == null) throw Exception('File not found: $path');
    return content;
  }

  @override
  void appendFile(String path, String contents) {
    if (readOnly) throw const FileSystemException('Read-only file system');
    files.update(_normalize(path), (old) => old + contents,
        ifAbsent: () => contents);
  }

  @override
  void deleteFile(String path) => files.remove(_normalize(path));

  final List<String> deletedDirectories = [];

  @override
  void deleteEmptyDirectory(String path) {
    if (!directoryExists(path)) deletedDirectories.add(_normalize(path));
  }

  @override
  void writeFile(String path, String contents) {
    if (readOnly) throw const FileSystemException('Read-only file system');
    writtenFiles.add(_normalize(path));
    files[_normalize(path)] = contents;
  }
}
