import 'package:pub_semver/pub_semver.dart';
import 'package:rps/src/rps.dart';
import 'package:test/test.dart';

void main() {
  group('UpdateState', () {
    test('knows nothing at first', () {
      const state = UpdateState.initial();

      expect(state.updateCheckedAt, isNull);
      expect(state.latestVersion, isNull);
      expect(state.lastUpdateAlertAt, isNull);
    });

    test('copyWith replaces only the given fields', () {
      final state = const UpdateState.initial().copyWith(
        latestVersion: Version.parse('1.0.0'),
      );

      expect(state.latestVersion, equals(Version.parse('1.0.0')));
      expect(state.updateCheckedAt, isNull);
    });
  });
}
