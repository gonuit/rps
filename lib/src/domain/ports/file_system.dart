/// Abstraction over file-system operations for testability.
abstract interface class FileSystem {
  /// Returns the path of the current working directory.
  String get currentDirectoryPath;

  /// Returns the path of the directory for temporary files.
  String get temporaryDirectoryPath;

  /// Returns `true` if a file exists at [path].
  bool fileExists(String path);

  /// Returns `true` if a directory exists at [path].
  bool directoryExists(String path);

  /// Reads the entire file at [path] as a string.
  String readFile(String path);

  /// Writes [contents] to the file at [path], creating it and its directory
  /// if necessary. Readers never see a partly written file.
  void writeFile(String path, String contents);

  /// Returns the paths of all directories directly inside the one at [path].
  List<String> listDirectoryPaths(String path);
}
