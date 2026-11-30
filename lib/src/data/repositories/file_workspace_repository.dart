import 'package:path/path.dart' as p;
import 'package:rps/src/data/data.dart';
import 'package:rps/src/domain/domain.dart';

/// A [WorkspaceRepository] that reads the `pubspec.yaml` files of a workspace.
class FileWorkspaceRepository implements WorkspaceRepository {
  static const _key = 'workspace';
  static final _unsupported = RegExp(r'[?\[\]{}]|\*\*');

  final FileSystem _fs;

  /// Creates a [FileWorkspaceRepository].
  const FileWorkspaceRepository(FileSystem fs) : _fs = fs;

  @override
  Workspace find(String directory) {
    final fs = _fs;
    final start = directory;
    while (true) {
      if (fs.fileExists(p.join(directory, Pubspec.filename))) {
        Pubspec? pubspec;
        try {
          pubspec = Pubspec.load(directory, fs: fs);
        } on RpsConfigException {
          // A broken file above the project is not a reason to fail.
          if (directory == start) rethrow;
        }
        if (pubspec != null && pubspec.parsed[_key] != null) {
          return _load(directory, pubspec, fs);
        }
      }
      final parent = p.dirname(directory);
      if (parent == directory) {
        throw RpsConfigException(
          'Cannot find a pub workspace. No ${Pubspec.filename} file with '
          'the "$_key" key in the current directory or above it.',
        );
      }
      directory = parent;
    }
  }

  static Workspace _load(String root, Pubspec rootPubspec, FileSystem fs) {
    final seen = {p.normalize(root)};
    final packages = <WorkspacePackage>[];

    void collect(String directory, Pubspec pubspec) {
      for (final path in _members(directory, pubspec, fs)) {
        if (!seen.add(p.normalize(path))) continue;
        final member = Pubspec.load(path, fs: fs);
        packages.add(
          WorkspacePackage(
            name: switch (member.parsed['name']) {
              final String name => name,
              _ => p.basename(path),
            },
            path: path,
            relativePath: p.split(p.relative(path, from: root)).join('/'),
            dependencies: {
              for (final key in const ['dependencies', 'dev_dependencies'])
                if (member.parsed[key] case final Map dependencies)
                  ...dependencies.keys.whereType<String>(),
            },
            project: FileProject.load(path, fs: fs, pubspec: member),
          ),
        );
        collect(path, member);
      }
    }

    collect(root, rootPubspec);
    return Workspace(packages);
  }

  static List<String> _members(
    String directory,
    Pubspec pubspec,
    FileSystem fs,
  ) {
    final entries = pubspec.parsed[_key];
    if (entries == null) return const [];
    if (entries is! List || entries.any((entry) => entry is! String)) {
      throw RpsConfigException(
        'The "$_key" key in ${p.join(directory, Pubspec.filename)} '
        'must be a list of paths.',
      );
    }
    return [
      for (final entry in entries.cast<String>())
        ..._expand(directory, entry, fs),
    ];
  }

  static List<String> _expand(String directory, String entry, FileSystem fs) {
    if (_unsupported.hasMatch(entry)) {
      throw RpsConfigException(
        'The workspace entry "$entry" uses a pattern that rps does not '
        'support. Only "*" within a path segment is supported.',
      );
    }

    bool hasPubspec(String path) =>
        fs.fileExists(p.join(path, Pubspec.filename));

    if (!entry.contains('*')) {
      final path = p.normalize(p.join(directory, entry));
      if (!hasPubspec(path)) {
        throw RpsConfigException(
          'The workspace package "$entry" has no ${Pubspec.filename} file.',
        );
      }
      return [path];
    }

    var paths = [directory];
    for (final segment in entry.split('/')) {
      if (segment.isEmpty || segment == '.') continue;
      if (!segment.contains('*')) {
        paths = [for (final path in paths) p.join(path, segment)];
        continue;
      }
      final pattern = RegExp(
        '^${segment.split('*').map(RegExp.escape).join('.*')}\$',
      );
      paths = [
        for (final path in paths)
          if (fs.directoryExists(path))
            ...fs.listDirectoryPaths(path).where((child) {
              final name = p.basename(child);
              return !name.startsWith('.') && pattern.hasMatch(name);
            }).toList()
              ..sort(),
      ];
    }
    return [
      for (final path in paths)
        if (hasPubspec(path)) p.normalize(path),
    ];
  }
}
