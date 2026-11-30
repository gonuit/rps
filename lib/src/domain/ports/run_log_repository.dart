/// Keeps the whole output of commands for later reading.
abstract interface class RunLogRepository {
  /// Saves [lines] written by the script [name] and returns where they
  /// are, or `null` when they could not be saved.
  String? save(String name, List<String> lines);
}
