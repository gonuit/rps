/// Interface for providing scripts data to the parser.
abstract class ScriptsSource {
  /// Returns the raw value of the `scripts` key, as it is in the file.
  Object getScripts();
}
