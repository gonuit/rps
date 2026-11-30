import 'dart:io';

import 'package:test/test.dart';

const _layers = ['domain', 'data', 'presentation'];

// Libraries a layer may use besides the Dart core ones and itself.
const _allowed = {
  'domain': {
    'dart:async',
    'dart:collection',
    'dart:math',
    'package:collection/',
    'package:meta/',
    'package:path/',
    'package:pub_semver/',
    'package:rps/src/domain/',
  },
  'data': {
    'dart:async',
    'dart:convert',
    'dart:io',
    'package:http/',
    'package:path/',
    'package:pub_semver/',
    'package:yaml/',
    'package:rps/src/domain/',
    'package:rps/src/data/',
  },
  'presentation': {
    'dart:async',
    'dart:convert',
    'dart:io',
    'dart:math',
    'package:args/',
    'package:rps/src/domain/',
    'package:rps/src/presentation/',
    'package:rps/src/version.dart',
  },
};

final _import = RegExp(r'''^(?:import|export)\s+'([^']+)''', multiLine: true);
final _serialization = RegExp(r'\b(?:toJson|fromJson|fromYaml|toYaml)\b');

// A definition of a conversion, as opposed to a call of one.
final _definition = RegExp(
  r'factory\s+\w+\.(?:fromJson|fromYaml)\b|'
  r'(?<![.\w])(?:toJson|fromJson|fromYaml)\s*\(',
);

Iterable<File> _dartFiles(String directory) => Directory(directory)
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'));

String _path(File file) => file.path.replaceAll(r'\', '/');

void main() {
  group('architecture', () {
    test('every source file belongs to a layer', () {
      final outside = _dartFiles('lib/src')
          .map(_path)
          .where((path) => !_layers.any((l) => path.contains('/src/$l/')))
          .toSet();

      expect(outside, {
        'lib/src/app.dart',
        'lib/src/rps.dart',
        'lib/src/version.dart',
      });
    });

    for (final layer in _layers) {
      test('$layer uses only what it is allowed to', () {
        final violations = <String>[];
        for (final file in _dartFiles('lib/src/$layer')) {
          final uris = _import
              .allMatches(file.readAsStringSync())
              .map((match) => match[1]!)
              .where((uri) => uri.contains(':'));
          for (final uri in uris) {
            if (_allowed[layer]!.any(uri.startsWith)) continue;
            violations.add('${_path(file)} imports $uri');
          }
        }

        expect(violations, isEmpty);
      });
    }

    test('the domain does not know how it is stored or shown', () {
      final violations = [
        for (final file in _dartFiles('lib/src/domain'))
          if (_serialization.hasMatch(file.readAsStringSync())) _path(file),
      ];

      expect(violations, isEmpty);
    });

    test('only models define how they are written and read', () {
      final violations = [
        for (final layer in const ['data', 'presentation'])
          for (final file in _dartFiles('lib/src/$layer'))
            if (!_path(file).contains('/models/') &&
                _definition.hasMatch(file.readAsStringSync()))
              _path(file),
      ];

      expect(violations, isEmpty);
    });
  });
}
