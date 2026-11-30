import 'package:rps/src/rps.dart';
import 'package:test/test.dart';

import '../../mocks/fake_file_system.dart';

void main() {
  group('FileRunLogRepository', () {
    test('writes the lines to a file named after the command', () {
      final fs = FakeFileSystem(files: {});

      final log = FileRunLogRepository(fs: fs).open('build android')!
        ..add('one')
        ..add('two');
      final path = log.close();

      expect(path?.replaceAll(r'\', '/'), '/tmp/rps-1/build-android.log');
      expect(fs.files['/tmp/rps-1/build-android.log'], 'one\ntwo\n');
    });

    test('gives commands with the same name their own files', () {
      final fs = FakeFileSystem(files: {});
      final repository = FileRunLogRepository(fs: fs);

      final paths = [
        for (final line in ['first', 'second', 'third'])
          (repository.open('test')!..add(line)).close()?.replaceAll(r'\', '/'),
      ];

      expect(paths, [
        '/tmp/rps-1/test.log',
        '/tmp/rps-1/test-2.log',
        '/tmp/rps-1/test-3.log',
      ]);
      expect(fs.files['/tmp/rps-1/test-2.log'], 'second\n');
    });

    test('writes a long output in parts', () {
      final fs = FakeFileSystem(files: {});
      final log = FileRunLogRepository(fs: fs).open('build')!;
      final line = 'x' * 1000;

      for (var i = 0; i < 100; i++) {
        log.add(line);
      }

      expect(fs.files['/tmp/rps-1/build.log'], isNotNull);
      log.close();
      expect(fs.files['/tmp/rps-1/build.log'], hasLength(100 * 1001));
    });

    test('removes a discarded log', () {
      final fs = FakeFileSystem(files: {});
      final log = FileRunLogRepository(fs: fs).open('build')!;
      for (var i = 0; i < 100; i++) {
        log.add('x' * 1000);
      }

      log.discard();

      expect(fs.files, isEmpty);
      expect(fs.deletedDirectories, ['/tmp/rps-1']);
    });

    test('keeps nothing when the directory cannot be created', () {
      final repository =
          FileRunLogRepository(fs: FakeFileSystem(readOnly: true));

      expect(repository.open('build'), isNull);
    });
  });
}
