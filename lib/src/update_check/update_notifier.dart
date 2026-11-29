import 'dart:async';

import 'package:rps/src/rps.dart';
import 'package:rps/src/update_check/clock.dart';
import 'package:rps/src/update_check/pub_dev_api.dart';
import 'package:rps/src/update_check/update_check_result.dart';
import 'package:rps/src/update_check/update_checker.dart';
import 'package:rps/src/utils/environment.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:rps/src/config/rps_config.dart';
import 'package:rps/src/version.dart';

/// Whether the update check may run in the given [environment].
bool shouldCheckForUpdates(Environment environment) =>
    !environment.isCI &&
    environment.stdoutHasTerminal &&
    !environment.updateCheckDisabled;

/// Displays a bordered update banner when a newer version is available.
class UpdateNotifier {
  final UpdateChecker _checker;
  final Console _console;
  final Duration _postAlertPause;

  /// Creates an [UpdateNotifier].
  UpdateNotifier({
    required UpdateChecker checker,
    required Console console,
    Duration postAlertPause = const Duration(seconds: 1),
  })  : _checker = checker,
        _console = console,
        _postAlertPause = postAlertPause;

  /// Creates an [UpdateNotifier] for rps that keeps its state in [config].
  factory UpdateNotifier.forRps({
    required RpsConfig config,
    required Console console,
    required Clock clock,
  }) {
    return UpdateNotifier(
      checker: UpdateChecker(
        currentVersion: Version.parse(rpsVersion),
        packageName: 'rps',
        api: PubDevApi(userAgent: 'rps/$rpsVersion'),
        config: config,
        clock: clock,
      ),
      console: console,
    );
  }

  /// Shows a banner when the last refresh found a newer version.
  Future<void> notifyIfUpdateAvailable() async {
    try {
      final result = _checker.pending;
      if (result == null) return;
      _render(result);
      _checker.markAlertShown();
      await Future.delayed(_postAlertPause);
    } catch (_) {}
  }

  /// Looks for a newer version for the next run. Never fails.
  Future<void> refresh() async {
    try {
      await _checker.refresh();
    } catch (_) {}
  }

  void _render(UpdateCheckResult result) {
    _console.writeBordered([
      boldRed('█▀█ █▀█ █▀▀'),
      boldRed('█▄▀ █▀▀ █▄▄'),
      boldRed('█ █ █   ▄▄█'),
      red('Run Pubspec Script'),
      '',
      'Update available ${gray(result.current.toString())} → ${green(result.latest.toString())}',
      'Run ${lightBlue('dart pub global activate rps')} to update',
    ]);
  }
}
