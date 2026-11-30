import 'package:rps/src/domain/domain.dart';

/// Finds pub workspaces.
abstract interface class WorkspaceRepository {
  /// Finds the workspace of [directory] or the nearest one above it.
  Workspace find(String directory);
}
