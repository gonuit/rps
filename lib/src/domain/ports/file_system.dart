/// Abstraction over file-system operations for testability.
abstract interface class FileSystem {
  /// Returns the path of the current working directory.
  String get currentDirectoryPath;

  /// Creates a directory for temporary files that only this user can read
  /// and returns its path. Its name starts with [prefix].
  String createTemporaryDirectory(String prefix);

  /// Returns `true` if a file exists at [path].
  bool fileExists(String path);

  /// Returns `true` if a directory exists at [path].
  bool directoryExists(String path);

  /// Reads the entire file at [path] as a string.
  String readFile(String path);

  /// Writes [contents] to the file at [path], creating it and its directory
  /// if necessary. Readers never see a partly written file.
  void writeFile(String path, String contents);

  /// Adds [contents] to the end of the file at [path], creating it if
  /// necessary.
  void appendFile(String path, String contents);

  /// Removes the file at [path], if it exists.
  void deleteFile(String path);

  /// Removes the directory at [path], if it exists and is empty.
  void deleteEmptyDirectory(String path);

  /// Returns the paths of all directories directly inside the one at [path].
  List<String> listDirectoryPaths(String path);
}
