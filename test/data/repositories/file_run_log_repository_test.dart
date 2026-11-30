import 'package:rps/src/rps.dart';
import 'package:test/test.dart';

import '../../mocks/fake_file_system.dart';

class _FixedClock implements Clock {
  @override
  DateTime now() => DateTime.utc(2026, 11, 30, 12, 0, 5);
}

void main() {
  group('FileRunLogRepository', () {
    test('saves the lines to a file named after the time and the script', () {
      final fs = FakeFileSystem(files: {});

      final path = FileRunLogRepository(fs: fs, clock: _FixedClock())
          .save('build android', ['one', 'two']);

      expect(
        path?.replaceAll(r'\', '/'),
        '/tmp/rps/20261130120005-build-android.log',
      );
      expect(
          fs.files['/tmp/rps/20261130120005-build-android.log'], 'one\ntwo\n');
    });

    test('returns nothing when the file cannot be written', () {
      final repository = FileRunLogRepository(
        fs: FakeFileSystem(readOnly: true),
        clock: _FixedClock(),
      );

      expect(repository.save('build', ['one']), isNull);
    });
  });
}
