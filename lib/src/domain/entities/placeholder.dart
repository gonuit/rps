/// The `${0}` and `${name}` placeholders of a command.
abstract final class Placeholder {
  /// Source of the pattern of an argument name.
  static const name = '[A-Za-z_][A-Za-z0-9_-]*';

  /// Matches a whole string that is an argument name.
  static final validName = RegExp('^$name\$');

  /// Matches a positional placeholder; the first group is its index.
  static final positional = pattern('([0-9]+)');

  /// Matches any placeholder; the first group is its index or name.
  static final any = pattern('([0-9]+|$name)');

  /// Returns a pattern of a placeholder whose key matches [key].
  static RegExp pattern(String key, {String before = '', String after = ''}) =>
      RegExp('$before\\\$\\{\\s*$key\\s*\\}$after');
}
