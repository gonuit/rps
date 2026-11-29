import 'package:pub_semver/pub_semver.dart';

import 'package:rps/src/config/rps_config.dart';
import 'package:rps/src/update_check/clock.dart';
import 'package:rps/src/update_check/pub_dev_api.dart';
import 'package:rps/src/update_check/update_check_policy.dart';
import 'package:rps/src/update_check/update_check_result.dart';

/// Keeps the latest version from pub.dev and decides when to show it.
class UpdateChecker {
  final Version _currentVersion;
  final String _packageName;
  final PubDevApi _api;
  final RpsConfig _config;
  final Clock _clock;
  final UpdateCheckPolicy _policy;
  final Duration _networkTimeout;

  /// Creates an [UpdateChecker].
  UpdateChecker({
    required Version currentVersion,
    required String packageName,
    required PubDevApi api,
    required RpsConfig config,
    required Clock clock,
    UpdateCheckPolicy policy = const UpdateCheckPolicy(),
    Duration networkTimeout = const Duration(seconds: 2),
  })  : _currentVersion = currentVersion,
        _packageName = packageName,
        _api = api,
        _config = config,
        _clock = clock,
        _policy = policy,
        _networkTimeout = networkTimeout;

  /// The update known from the last refresh, unless it was shown recently.
  UpdateCheckResult? get pending {
    final data = _config.data;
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
    _config.update(_config.data.copyWith(
      lastUpdateAlertAt: _clock.now(),
    ));
  }

  /// Asks pub.dev for the latest version, unless it was asked recently.
  ///
  /// The attempt is recorded first, so a failure is not repeated on every
  /// run.
  Future<void> refresh() async {
    final now = _clock.now();
    if (!_policy.shouldRefreshCache(_config.data.updateCheckedAt, now)) return;
    _config.update(_config.data.copyWith(updateCheckedAt: now));

    final rawVersion =
        await _api.getLastVersion(_packageName).timeout(_networkTimeout);
    _config.update(
      _config.data.copyWith(latestVersion: Version.parse(rawVersion)),
    );
  }
}
