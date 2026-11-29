import 'dart:convert';
import 'dart:io';

import 'package:json_schema/json_schema.dart';
import 'package:rps/src/models/interpreter.dart';
import 'package:rps/src/rps.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../mocks/fake_platform.dart';

const _valid = {
  'a string': 'build: flutter build',
  'nested groups with hooks': r'''
build:
  $before: echo before
  $after: echo after
  $cwd: app
  $env: {A: 1, B: text, C: true}
  $envFile: [.env, .env.local]
  android:
    apk: flutter build apk
''',
  'a script with every key': r'''
deploy:
  $description: Deploys
  $before: rps build
  $script: echo ${target} ${0}
  $after: echo done
  $args:
    target:
    flavor: dev
  $confirm: Deploy?
  $cwd: app
  $env: {A: b}
  $envFile: .env
''',
  'platform scripts': r'''
clean:
  $script:
    $windows: echo windows
    $default: echo other
''',
  'steps and parallel': r'''
check:
  $steps:
    - rps a
    - echo b
  $confirm: true
both:
  $parallel:
    - echo a
    - echo b
''',
};

const _invalid = {
  'an unknown special key': 'a:\n  \$descripton: x\n  \$script: echo',
  'a list as a script': 'a: [x]',
  'a number as a script': 'a: 5',
  'two kinds of a script': 'a:\n  \$script: x\n  \$steps: [y]',
  'empty steps': 'a:\n  \$steps: []',
  'a hook that is not a string': 'a:\n  \$before: [x]\n  \$script: y',
  'a description that is not a string': 'a:\n  \$description: 3\n  \$script: y',
  'a misspelled platform key': 'a:\n  \$script:\n    \$linx: x',
  r'$default outside of $script': 'a:\n  \$default: x\n  b: y',
  r'$args in a group': 'a:\n  \$args: {x: y}\n  b: y',
  r'$confirm in a group': 'a:\n  \$confirm: true\n  b: y',
  'an invalid argument name': 'a:\n  \$args: {"1x": y}\n  \$script: y',
  'an argument default that is a list': 'a:\n  \$args: {x: [y]}\n  \$script: y',
  'an empty confirmation': 'a:\n  \$confirm: ""\n  \$script: y',
  r'$cwd that is not a path': 'a:\n  \$cwd: [x]\n  \$script: y',
  r'$env that is not a map': 'a:\n  \$env: x\n  \$script: y',
  'an env value that is a list': 'a:\n  \$env: {A: [x]}\n  \$script: y',
  r'$envFile that is a map': 'a:\n  \$envFile: {x: y}\n  \$script: y',
  'a script with nested scripts': 'a:\n  \$script: x\n  b: y',
};

Object? _plain(Object? yaml) => jsonDecode(jsonEncode(yaml));

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('schema/$name').readAsStringSync()) as Map<String, dynamic>;

final _rps = _read('rps.schema.json');

final _schema = JsonSchema.create(_rps);

bool _schemaAccepts(String scripts) =>
    _schema.validate({'scripts': _plain(loadYaml(scripts))}).isValid;

List<String> _analyzerErrors(String scripts) {
  final errors = <String>[];
  void visit(ScriptNode node) {
    if (node.error != null) errors.add(node.error!);
    if (node is ScriptGroup) node.children.values.forEach(visit);
  }

  visit(
    const ScriptsAnalyzer(platform: FakePlatform()).analyze(loadYaml(scripts)),
  );
  return errors;
}

void main() {
  group('rps.schema.json', () {
    for (final MapEntry(key: name, value: scripts) in _valid.entries) {
      test('accepts $name, as rps does', () {
        expect(_analyzerErrors(scripts), isEmpty);
        expect(_schemaAccepts(scripts), isTrue);
      });
    }

    for (final MapEntry(key: name, value: scripts) in _invalid.entries) {
      test('rejects $name, as rps does', () {
        expect(_analyzerErrors(scripts), isNotEmpty);
        expect(_schemaAccepts(scripts), isFalse);
      });
    }

    test('knows every special key', () {
      final text = jsonEncode(_rps);
      for (final key in ScriptsParser.specialKeys) {
        expect(text, contains('"$key"'), reason: key);
      }
    });

    test('lists the supported interpreters', () {
      final definitions = _rps['definitions'] as Map<String, dynamic>;
      List<dynamic> interpreters(String name) =>
          definitions[name]['properties']['interpreter']['enum'] as List;

      expect(
        interpreters('unix'),
        unorderedEquals(UnixInterpreter.values.map((i) => i.value)),
      );
      expect(
        interpreters('windows'),
        unorderedEquals(WindowsInterpreter.values.map((i) => i.value)),
      );
    });

    test('accepts the settings of rps.yaml and rejects unknown keys', () {
      bool accepts(String yaml) =>
          _schema.validate(_plain(loadYaml(yaml))).isValid;

      expect(accepts('macos:\n  interpreter: zsh\nscripts:\n  a: b'), isTrue);
      expect(accepts('script:\n  a: b'), isFalse);
      expect(accepts('macos:\n  interpreter: fish'), isFalse);
    });

    test('accepts the examples of the README', () {
      final readme = File('README.md').readAsStringSync();
      final blocks = RegExp(r'```yaml\r?\n(.*?)```', dotAll: true)
          .allMatches(readme)
          .map((match) => match[1]!);
      var checked = 0;
      for (final block in blocks) {
        final yaml = loadYaml(block);
        if (yaml is! Map || yaml['scripts'] is! Map) continue;
        checked++;
        expect(
          _schema.validate({'scripts': _plain(yaml['scripts'])}).isValid,
          isTrue,
          reason: block,
        );
      }
      expect(checked, greaterThan(10));
    });
  });

  group('pubspec.schema.json', () {
    final schema = JsonSchema.create(
      _read('pubspec.schema.json'),
      refProvider: RefProvider.sync(
        (ref) => ref.contains('rps.schema.json') ? _rps : <String, dynamic>{},
      ),
    );

    test('checks the scripts of a pubspec', () {
      bool accepts(String yaml) =>
          schema.validate(_plain(loadYaml(yaml))).isValid;

      expect(accepts('name: app\nscripts:\n  a: echo a'), isTrue);
      expect(accepts('name: app\nscripts:\n  a: [x]'), isFalse);
    });
  });
}
