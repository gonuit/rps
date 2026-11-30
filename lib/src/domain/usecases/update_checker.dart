import 'package:pub_semver/pub_semver.dart';
import 'package:rps/src/domain/domain.dart';

/// Keeps the latest published version and decides when to show it.
class UpdateChecker {
  final Version _currentVersion;
  final String _packageName;
  final PackageRegistry _registry;
  final UpdateStateRepository _state;
  final Clock _clock;
  final UpdateCheckPolicy _policy;
  final Duration _networkTimeout;

  /// Creates an [UpdateChecker].
  UpdateChecker({
    required Version currentVersion,
    required String packageName,
    required PackageRegistry registry,
    required UpdateStateRepository state,
    required Clock clock,
    UpdateCheckPolicy policy = const UpdateCheckPolicy(),
    Duration networkTimeout = const Duration(seconds: 2),
  })  : _currentVersion = currentVersion,
        _packageName = packageName,
        _registry = registry,
        _state = state,
        _clock = clock,
        _policy = policy,
        _networkTimeout = networkTimeout;

  /// The update known from the last refresh, unless it was shown recently.
  UpdateCheckResult? get pending {
    final data = _state.read();
    final latest = data.latestVersion;
    if (latest == null) return null;
    if (!_policy.shouldShowAlert(data.lastUpdateAlertAt, _clock.now())) {
      return null;
    }
    final result = UpdateCheckResult(current: _currentVersion, latest: latest);
    return result.hasUpdate ? result : null;
  }

  /// Records that the update alert was shown to prevent repeated alerts.
  void markAlertShown() {
    _state.write(_state.read().copyWith(lastUpdateAlertAt: _clock.now()));
  }

  /// Asks the registry for the latest version, unless it was asked recently.
  ///
  /// The attempt is recorded first, so a failure is not repeated on every
  /// run.
  Future<void> refresh() async {
    final now = _clock.now();
    if (!_policy.shouldRefreshCache(_state.read().updateCheckedAt, now)) return;
    _state.write(_state.read().copyWith(updateCheckedAt: now));

    final rawVersion =
        await _registry.latestVersion(_packageName).timeout(_networkTimeout);
    _state.write(
      _state.read().copyWith(latestVersion: Version.parse(rawVersion)),
    );
  }
}
