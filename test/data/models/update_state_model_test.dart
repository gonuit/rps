import 'package:pub_semver/pub_semver.dart';
import 'package:rps/src/rps.dart';
import 'package:test/test.dart';

void main() {
  group('UpdateStateModel', () {
    test('survives a round trip through JSON', () {
      final original = UpdateStateModel(
        updateCheckedAt: DateTime.utc(2026, 3, 15),
        latestVersion: Version.parse('1.2.3'),
        lastUpdateAlertAt: DateTime.utc(2026, 3, 16),
      );

      final restored = UpdateStateModel.fromJson(original.toJson());

      expect(restored.updateCheckedAt, equals(original.updateCheckedAt));
      expect(restored.latestVersion, equals(original.latestVersion));
      expect(restored.lastUpdateAlertAt, equals(original.lastUpdateAlertAt));
    });

    test('writes dates in UTC and leaves unknown values empty', () {
      final json = UpdateStateModel.of(
        const UpdateState.initial().copyWith(
          updateCheckedAt: DateTime.utc(2026, 3, 15),
        ),
      ).toJson();

      expect(json, {
        'updateCheckedAt': '2026-03-15T00:00:00.000Z',
        'lastUpdateAlertAt': null,
        'latestVersion': null,
      });
    });
  });
}
