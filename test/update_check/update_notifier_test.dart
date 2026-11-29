import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:rps/rps.dart';
import 'package:rps/src/config/rps_config.dart';
import 'package:rps/src/update_check/clock.dart';
import 'package:rps/src/update_check/pub_dev_api.dart';
import 'package:rps/src/update_check/update_checker.dart';
import 'package:rps/src/update_check/update_notifier.dart';
import 'package:test/test.dart';

import '../mocks/fake_environment.dart';
import '../mocks/fake_file_system.dart';
import '../mocks/stream_sink_controller.dart';

class _FixedClock implements Clock {
  @override
  DateTime now() => DateTime.utc(2026, 1, 1);
}

class _FailingWritesFileSystem extends FakeFileSystem {
  @override
  void writeFile(String path, String contents) {
    throw const FileSystemException('Read-only file system');
  }
}

UpdateNotifier _notifier(
  StreamSinkController sink,
  MockClientHandler handler, {
  FakeFileSystem? fs,
}) {
  return UpdateNotifier(
    checker: UpdateChecker(
      currentVersion: Version.parse('1.0.0'),
      packageName: 'rps',
      api: PubDevApi(client: MockClient(handler)),
      config: RpsConfig.load('/pkg', fs: fs ?? FakeFileSystem()),
      clock: _FixedClock(),
    ),
    console: Console(sink: sink),
    postAlertPause: Duration.zero,
  );
}

Future<void> _check(UpdateNotifier notifier) async {
  await notifier.refresh();
  await notifier.notifyIfUpdateAvailable();
}

void main() {
  group('shouldCheckForUpdates', () {
    test('is true on a terminal outside CI', () {
      expect(shouldCheckForUpdates(const FakeEnvironment()), isTrue);
    });

    test('is false in CI', () {
      expect(shouldCheckForUpdates(const FakeEnvironment(isCI: true)), isFalse);
    });

    test('is false when stdout is not a terminal', () {
      expect(
        shouldCheckForUpdates(const FakeEnvironment(stdoutHasTerminal: false)),
        isFalse,
      );
    });

    test('is false when disabled with the variable', () {
      expect(
        shouldCheckForUpdates(const FakeEnvironment(updateCheckDisabled: true)),
        isFalse,
      );
    });
  });

  group('UpdateNotifier', () {
    test('shows a banner when a newer version is available', () async {
      final sink = StreamSinkController();
      await _check(_notifier(
        sink,
        (_) async => http.Response('{"latest":{"version":"2.0.0"}}', 200),
      ));

      expect(sink.plainLines.join('\n'), contains('1.0.0 → 2.0.0'));
    });

    test('stays silent when up to date', () async {
      final sink = StreamSinkController();
      await _check(_notifier(
        sink,
        (_) async => http.Response('{"latest":{"version":"1.0.0"}}', 200),
      ));

      expect(sink.lines, isEmpty);
    });

    test('ignores TLS errors', () async {
      final sink = StreamSinkController();
      await _check(_notifier(
        sink,
        (_) async => throw const HandshakeException('bad certificate'),
      ));

      expect(sink.lines, isEmpty);
    });

    test('ignores unexpected response shape', () async {
      final sink = StreamSinkController();
      await _check(_notifier(
        sink,
        (_) async => http.Response('{"latest":null}', 200),
      ));

      expect(sink.lines, isEmpty);
    });

    test('ignores non-JSON error responses', () async {
      final sink = StreamSinkController();
      await _check(_notifier(
        sink,
        (_) async => http.Response('<html>503</html>', 503),
      ));

      expect(sink.lines, isEmpty);
    });

    test('ignores config write failures', () async {
      final sink = StreamSinkController();
      await _check(_notifier(
        sink,
        (_) async => http.Response('{"latest":{"version":"2.0.0"}}', 200),
        fs: _FailingWritesFileSystem(),
      ));
    });

    test('shows nothing until a refresh has found a newer version', () async {
      final sink = StreamSinkController();
      final notifier = _notifier(
        sink,
        (_) async => http.Response('{"latest":{"version":"2.0.0"}}', 200),
      );

      await notifier.notifyIfUpdateAvailable();
      expect(sink.lines, isEmpty);

      await notifier.refresh();
      await notifier.notifyIfUpdateAvailable();
      expect(sink.plainLines.join('\n'), contains('1.0.0 → 2.0.0'));
    });

    test('does not ask again right after a failed request', () async {
      var requests = 0;
      final notifier = _notifier(StreamSinkController(), (_) async {
        requests++;
        throw const SocketException('offline');
      });

      await notifier.refresh();
      await notifier.refresh();

      expect(requests, equals(1));
    });
  });
}
