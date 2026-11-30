import 'package:rps/src/cli/models/script_list_dto.dart';
import 'package:rps/src/rps.dart';
import 'package:test/test.dart';

void main() {
  group('ScriptListDto', () {
    test('describes a script with every stable key', () {
      final dto = ScriptListDto.from([
        ScriptInfo(
          keys: const ['build', 'apk'],
          script: const Script(
            command: r'flutter build ${0} --flavor ${flavor}',
            description: 'Builds',
            args: [ScriptArgument('flavor', defaultValue: 'dev')],
          ),
          workingDirectory: 'app',
          environment: const {'TOKEN': 'secret'},
          envFiles: const ['.env'],
          confirmation: 'Sure?',
        ),
      ]);

      expect(dto.toJson(), {
        'scripts': [
          {
            'path': 'build apk',
            'command': r'flutter build ${0} --flavor ${flavor}',
            'description': 'Builds',
            'arguments': [
              {
                'name': r'${0}',
                'index': 0,
                'option': null,
                'required': true,
                'default': null,
              },
              {
                'name': 'flavor',
                'index': null,
                'option': '--flavor',
                'required': false,
                'default': 'dev',
              },
            ],
            'steps': null,
            'parallel': null,
            'cwd': 'app',
            'env': ['TOKEN'],
            'envFiles': ['.env'],
            'confirm': 'Sure?',
            'errors': <String>[],
          },
        ],
      });
    });
  });
}
