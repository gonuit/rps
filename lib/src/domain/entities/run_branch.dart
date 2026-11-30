/// One of the commands that run at the same time.
class RunBranch {
  /// The name shown next to every line of its output.
  final String label;

  /// Its position among the commands that run together.
  final int index;

  /// The length of the longest label among them.
  final int width;

  /// Creates a [RunBranch].
  const RunBranch({
    required this.label,
    required this.index,
    required this.width,
  });
}
