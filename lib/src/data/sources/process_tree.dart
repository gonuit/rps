import 'dart:io' as io;

/// A running process of the system.
class ProcessEntry {
  /// The id of the process.
  final int pid;

  /// The id of the process that started it.
  final int parent;

  /// When it started, which tells it apart from a later process that got
  /// the same id.
  final String started;

  /// Creates a [ProcessEntry].
  const ProcessEntry({
    required this.pid,
    required this.parent,
    required this.started,
  });

  @override
  bool operator ==(Object other) =>
      other is ProcessEntry && other.pid == pid && other.started == started;

  @override
  int get hashCode => Object.hash(pid, started);
}

/// Reads the processes from the output of `ps -A -o pid=,ppid=,stat=,lstart=`.
///
/// Processes that have ended but are not collected yet are left out.
List<ProcessEntry> parseProcessList(String output) {
  final entries = <ProcessEntry>[];
  for (final line in output.split('\n')) {
    final fields = line.trim().split(RegExp(r'\s+'));
    if (fields.length < 4) continue;
    final pid = int.tryParse(fields[0]);
    final parent = int.tryParse(fields[1]);
    if (pid == null || parent == null || fields[2].startsWith('Z')) continue;
    entries.add(ProcessEntry(
      pid: pid,
      parent: parent,
      started: fields.skip(3).join(' '),
    ));
  }
  return entries;
}

/// Reads a process from the content of its `/proc/<pid>/stat` file on Linux.
///
/// Gives null for a process that has ended but is not collected yet.
ProcessEntry? parseProcessStat(int pid, String stat) {
  // The name of the program is in parentheses and may contain anything.
  final fields = stat.substring(stat.lastIndexOf(')') + 1).trim().split(' ');
  if (fields.length < 20 || fields[0] == 'Z') return null;
  final parent = int.tryParse(fields[1]);
  if (parent == null) return null;
  return ProcessEntry(pid: pid, parent: parent, started: fields[19]);
}

/// Returns the processes that [pid] started, directly or not, out of [all].
List<ProcessEntry> descendantsOf(int pid, List<ProcessEntry> all) {
  final children = <int, List<ProcessEntry>>{};
  for (final entry in all) {
    children.putIfAbsent(entry.parent, () => []).add(entry);
  }
  final found = <ProcessEntry>[];
  final seen = {pid};
  final queue = [pid];
  while (queue.isNotEmpty) {
    for (final child
        in children[queue.removeLast()] ?? const <ProcessEntry>[]) {
      if (!seen.add(child.pid)) continue;
      found.add(child);
      queue.add(child.pid);
    }
  }
  return found;
}

List<ProcessEntry> _readProc() {
  final entries = <ProcessEntry>[];
  for (final directory in io.Directory('/proc').listSync(followLinks: false)) {
    final pid = int.tryParse(directory.uri.pathSegments.lastWhere(
      (segment) => segment.isNotEmpty,
    ));
    if (pid == null) continue;
    try {
      final entry = parseProcessStat(
        pid,
        io.File('/proc/$pid/stat').readAsStringSync(),
      );
      if (entry != null) entries.add(entry);
    } on io.FileSystemException {
      // The process ended meanwhile.
    }
  }
  return entries;
}

/// Lists the running processes, or nothing when the system cannot tell.
Future<List<ProcessEntry>> listProcesses() async {
  try {
    if (io.Platform.isLinux) return _readProc();
    final result = await io.Process.run(
      'ps',
      ['-A', '-o', 'pid=,ppid=,stat=,lstart='],
    );
    return result.exitCode == 0
        ? parseProcessList('${result.stdout}')
        : const [];
  } on io.IOException {
    return const [];
  }
}
