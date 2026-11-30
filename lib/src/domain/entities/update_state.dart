import 'package:pub_semver/pub_semver.dart';

/// What rps remembers about its update check.
class UpdateState {
  /// When the last update check was performed.
  final DateTime? updateCheckedAt;

  /// The latest known version on pub.dev.
  final Version? latestVersion;

  /// When the last update alert was shown to the user.
  final DateTime? lastUpdateAlertAt;

  /// Creates a [UpdateState].
  const UpdateState({
    required this.updateCheckedAt,
    required this.latestVersion,
    required this.lastUpdateAlertAt,
  });

  /// The state before the first check.
  const UpdateState.initial()
      : this(
          updateCheckedAt: null,
          latestVersion: null,
          lastUpdateAlertAt: null,
        );

  /// Returns a copy with the given fields replaced.
  UpdateState copyWith({
    DateTime? updateCheckedAt,
    Version? latestVersion,
    DateTime? lastUpdateAlertAt,
  }) =>
      UpdateState(
        updateCheckedAt: updateCheckedAt ?? this.updateCheckedAt,
        latestVersion: latestVersion ?? this.latestVersion,
        lastUpdateAlertAt: lastUpdateAlertAt ?? this.lastUpdateAlertAt,
      );
}
