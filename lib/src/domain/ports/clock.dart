/// Abstraction over time so time-dependent logic is unit-testable.
abstract interface class Clock {
  /// Returns the current date and time.
  DateTime now();
}
