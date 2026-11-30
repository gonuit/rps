import 'package:pub_semver/pub_semver.dart';
import 'package:rps/src/rps.dart';
import 'package:test/test.dart';

import '../../mocks/fake_file_system.dart';

const _path = '/pkg/update_check.json';

void main() {
  group('FileUpdateStateRepository', () {
    test('starts empty and writes nothing when the file does not exist', () {
      final fs = FakeFileSystem(files: {}, directories: {});

      final state = FileUpdateStateRepository('/pkg', fs: fs).read();

      expect(state.updateCheckedAt, isNull);
      expect(state.latestVersion, isNull);
      expect(state.lastUpdateAlertAt, isNull);
      expect(fs.writtenFiles, isEmpty);
    });

    test('reads the saved state', () {
      final fs = FakeFileSystem(
        files: {
          _path: '{"updateCheckedAt": "2026-01-01T00:00:00.000Z", '
              '"latestVersion": "1.0.0"}',
        },
      );

      final state = FileUpdateStateRepository('/pkg', fs: fs).read();

      expect(state.latestVersion, equals(Version.parse('1.0.0')));
      expect(state.updateCheckedAt, equals(DateTime.utc(2026, 1, 1)));
    });

    test('starts empty when the file is damaged', () {
      for (final content in ['not json', '[]']) {
        final fs = FakeFileSystem(files: {_path: content});

        final state = FileUpdateStateRepository('/pkg', fs: fs).read();

        expect(state.latestVersion, isNull, reason: content);
      }
    });

    test('starts empty when the directory cannot be read', () {
      final repository =
          FileUpdateStateRepository('/pkg', fs: FakeFileSystem(readOnly: true));

      expect(repository.read().latestVersion, isNull);
    });

    test('saves the state and returns it afterwards', () {
      final fs = FakeFileSystem(files: {});
      final repository = FileUpdateStateRepository('/pkg', fs: fs);

      repository.write(
        repository.read().copyWith(latestVersion: Version.parse('2.0.0')),
      );

      expect(repository.read().latestVersion, equals(Version.parse('2.0.0')));
      expect(fs.files[_path], contains('2.0.0'));
    });
  });
}
