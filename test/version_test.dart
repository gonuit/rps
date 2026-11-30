import 'dart:io';

import 'package:rps/src/version.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  test('rpsVersion is the version from pubspec.yaml', () {
    final pubspec = loadYaml(File('pubspec.yaml').readAsStringSync()) as Map;

    expect(rpsVersion, equals(pubspec['version']));
  });
}
