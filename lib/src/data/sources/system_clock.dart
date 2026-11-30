import 'package:rps/src/domain/domain.dart';

/// A [Clock] backed by [DateTime.now].
class SystemClock implements Clock {
  /// Creates a [SystemClock].
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
