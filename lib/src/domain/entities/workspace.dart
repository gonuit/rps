import 'package:rps/src/domain/domain.dart';

/// A package that belongs to a pub workspace.
class WorkspacePackage {
  /// The name from its `pubspec.yaml`.
  final String name;

  /// The directory of the package.
  final String path;

  /// The directory of the package relative to the workspace, with `/`.
  final String relativePath;

  /// Names of the packages it depends on, including dev dependencies.
  final Set<String> dependencies;

  /// The rps setup of the package.
  final Project project;

  /// Creates a [WorkspacePackage].
  const WorkspacePackage({
    required this.name,
    required this.path,
    required this.relativePath,
    required this.dependencies,
    required this.project,
  });
}

/// A pub workspace: a root `pubspec.yaml` with the `workspace` key.
class Workspace {
  /// The packages of the workspace without its root, dependencies first.
  final List<WorkspacePackage> packages;

  /// Creates a [Workspace] of [packages], which can be in any order.
  Workspace(List<WorkspacePackage> packages) : packages = _sort(packages);

  static List<WorkspacePackage> _sort(List<WorkspacePackage> packages) {
    final names = {for (final package in packages) package.name};
    final pending = [...packages];
    final done = <String>{};
    final sorted = <WorkspacePackage>[];
    while (pending.isNotEmpty) {
      final index = pending.indexWhere(
        (package) => package.dependencies
            .where((name) => names.contains(name) && name != package.name)
            .every(done.contains),
      );
      // Packages that depend on each other keep the order of the list.
      final next = pending.removeAt(index < 0 ? 0 : index);
      done.add(next.name);
      sorted.add(next);
    }
    return sorted;
  }
}
