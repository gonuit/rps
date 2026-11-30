import 'package:meta/meta.dart';
import 'package:rps/src/domain/domain.dart';

/// Base class for all script execution events.
@immutable
abstract class ExecutionEvent {
  /// The context in which this event was resolved.
  Context get context;

  /// The full script path for this event.
  String get path;
}
