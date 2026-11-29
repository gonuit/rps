import 'package:rps/src/rps.dart';
import 'package:yaml/yaml.dart';

class FakeScriptSource implements ScriptsSource {
  final String pubspecContent;

  FakeScriptSource(this.pubspecContent);

  @override
  dynamic getScripts() {
    return loadYaml(pubspecContent)['scripts'];
  }
}
