import 'package:rps/src/domain/domain.dart';

/// The rps setup of the project in a directory.
abstract interface class Project {
  /// The directory of the project.
  String get directory;

  /// Where the scripts are defined.
  ScriptsSource get scripts;

  /// Whether the project defines any scripts.
  bool get hasScripts;

  /// The shell that runs the scripts of the project on [platform].
  Shell shell(Platform platform);
}

/// Reads the rps setup of projects.
abstract interface class ProjectRepository {
  /// Reads the setup of the project in [directory].
  Project load(String directory);
}
