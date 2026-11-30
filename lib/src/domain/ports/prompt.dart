/// Asks the user for a line of text.
abstract interface class Prompt {
  /// Shows [message] and returns the answer.
  ///
  /// Asks again until [validate] accepts the answer.
  String ask(String message, {bool Function(String answer)? validate});
}
