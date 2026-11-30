/// Abstraction over platform identification for testability.
abstract interface class Platform {
  /// Whether the current platform is Windows.
  bool get isWindows;

  /// Whether the current platform is macOS.
  bool get isMacOS;

  /// Whether the current platform is Linux.
  bool get isLinux;

  /// The operating system name (e.g. `'linux'`, `'macos'`, `'windows'`).
  String get operatingSystem;
}
