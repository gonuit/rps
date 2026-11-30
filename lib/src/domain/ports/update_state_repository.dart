import 'package:rps/src/domain/domain.dart';

/// Keeps the [UpdateState] between runs.
abstract interface class UpdateStateRepository {
  /// The saved state, or the initial one.
  UpdateState read();

  /// Saves [state].
  void write(UpdateState state);
}
