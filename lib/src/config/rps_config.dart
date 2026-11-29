import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:rps/src/utils/file_system.dart';

/// Reads and writes the state of the update check.
class RpsConfig {
  final String _filePath;
  final FileSystem _fs;

  /// The current configuration data.
  RpsConfigData get data => _data;
  RpsConfigData _data;

  RpsConfig._({
    required String filePath,
    required RpsConfigData data,
    required FileSystem fs,
  })  : _data = data,
        _filePath = filePath,
        _fs = fs;

  /// The name of the file that holds the state.
  static const filename = 'update_check.json';

  /// Loads the state kept in [directoryPath], or an empty one.
  factory RpsConfig.load(String directoryPath, {required FileSystem fs}) {
    final path = p.join(directoryPath, filename);
    var data = RpsConfigData.initial();
    if (fs.fileExists(path)) {
      try {
        data = RpsConfigData.fromJson(jsonDecode(fs.readFile(path)));
      } catch (_) {
        // A damaged file is replaced on the next update.
      }
    }
    return RpsConfig._(filePath: path, data: data, fs: fs);
  }

  /// Persists [data] to disk and updates the in-memory state.
  void update(RpsConfigData data) {
    _fs.writeFile(
      _filePath,
      const JsonEncoder.withIndent('  ').convert(data.toJson()),
    );
    _data = data;
  }
}

/// Holds the serialisable configuration values.
class RpsConfigData {
  /// When the last update check was performed.
  final DateTime? updateCheckedAt;

  /// The latest known version on pub.dev.
  final Version? latestVersion;

  /// When the last update alert was shown to the user.
  final DateTime? lastUpdateAlertAt;

  /// Creates a [RpsConfigData].
  RpsConfigData({
    required this.updateCheckedAt,
    required this.latestVersion,
    required this.lastUpdateAlertAt,
  });

  /// Returns a config with all fields set to null.
  factory RpsConfigData.initial() => RpsConfigData(
        updateCheckedAt: null,
        latestVersion: null,
        lastUpdateAlertAt: null,
      );

  /// Returns a copy with the given fields replaced.
  RpsConfigData copyWith({
    DateTime? updateCheckedAt,
    Version? latestVersion,
    DateTime? lastUpdateAlertAt,
  }) =>
      RpsConfigData(
        updateCheckedAt: updateCheckedAt ?? this.updateCheckedAt,
        latestVersion: latestVersion ?? this.latestVersion,
        lastUpdateAlertAt: lastUpdateAlertAt ?? this.lastUpdateAlertAt,
      );

  /// Deserialises from a JSON map.
  static RpsConfigData fromJson(Map<String, dynamic> json) {
    return RpsConfigData(
      updateCheckedAt: json['updateCheckedAt'] != null
          ? DateTime.parse(json['updateCheckedAt'])
          : null,
      latestVersion: json['latestVersion'] != null
          ? Version.parse(json['latestVersion'])
          : null,
      lastUpdateAlertAt: json['lastUpdateAlertAt'] != null
          ? DateTime.parse(json['lastUpdateAlertAt'])
          : null,
    );
  }

  /// Serialises to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'updateCheckedAt': updateCheckedAt?.toUtc().toIso8601String(),
      'lastUpdateAlertAt': lastUpdateAlertAt?.toUtc().toIso8601String(),
      'latestVersion': latestVersion?.toString(),
    };
  }
}
