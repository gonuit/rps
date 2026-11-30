/// Knows the versions of published packages.
abstract interface class PackageRegistry {
  /// The latest version of the package named [packageName].
  Future<String> latestVersion(String packageName);
}
