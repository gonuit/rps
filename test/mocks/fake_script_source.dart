import 'package:yaml/yaml.dart';
import 'package:rps/src/rps.dart';

class FakeScriptSource implements ScriptsSource {
  final String pubspecContent;

  FakeScriptSource(this.pubspecContent);

  @override
  Object getScripts() => (loadYaml(pubspecContent) as Map)['scripts'] as Object;
}
