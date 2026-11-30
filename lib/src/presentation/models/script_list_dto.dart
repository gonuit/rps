import 'package:rps/src/domain/domain.dart';

/// The output of `rps ls --json`. The keys are stable.
class ScriptListDto {
  /// Every script of the project.
  final List<ScriptDto> scripts;

  /// Creates a [ScriptListDto].
  const ScriptListDto({required this.scripts});

  /// Describes the [scripts] of a project.
  factory ScriptListDto.from(Iterable<ScriptInfo> scripts) =>
      ScriptListDto(scripts: scripts.map(ScriptDto.from).toList());

  /// The JSON form.
  Map<String, dynamic> toJson() => {
        'scripts': [for (final script in scripts) script.toJson()],
      };
}

/// One script in the output of `rps ls --json`.
class ScriptDto {
  /// What is typed after `rps` to run the script.
  final String path;

  /// The command for the current platform.
  final String command;

  /// Text shown in lists.
  final String? description;

  /// Positional arguments first, then named ones.
  final List<ScriptArgumentDto> arguments;

  /// Commands run one after another, if the script is a sequence.
  final List<String>? steps;

  /// Commands run at the same time, if the script is a parallel group.
  final List<String>? parallel;

  /// Directory the script runs in, if set.
  final String? cwd;

  /// Names of the variables set for the script. Values may be secrets.
  final List<String> env;

  /// Env files loaded for the script.
  final List<String> envFiles;

  /// The question asked before the script runs, if any.
  final String? confirm;

  /// The reasons the script cannot be run.
  final List<String> errors;

  /// Creates a [ScriptDto].
  const ScriptDto({
    required this.path,
    required this.command,
    required this.description,
    required this.arguments,
    required this.steps,
    required this.parallel,
    required this.cwd,
    required this.env,
    required this.envFiles,
    required this.confirm,
    required this.errors,
  });

  /// Describes a [script].
  factory ScriptDto.from(ScriptInfo script) => ScriptDto(
        path: script.path,
        command: script.command,
        description: script.description,
        arguments: [
          ...script.commandArguments.map(ScriptArgumentDto.positional),
          ...script.declaredArguments.map(ScriptArgumentDto.named),
        ],
        steps: script.steps,
        parallel: script.parallel,
        cwd: script.workingDirectory,
        env: script.environment.keys.toList(),
        envFiles: script.envFiles,
        confirm: script.confirmation,
        errors: script.errors,
      );

  /// The JSON form.
  Map<String, dynamic> toJson() => {
        'path': path,
        'command': command,
        'description': description,
        'arguments': [for (final argument in arguments) argument.toJson()],
        'steps': steps,
        'parallel': parallel,
        'cwd': cwd,
        'env': env,
        'envFiles': envFiles,
        'confirm': confirm,
        'errors': errors,
      };
}

/// One argument of a script in the output of `rps ls --json`.
class ScriptArgumentDto {
  /// The placeholder of a positional argument, or the name of a named one.
  final String name;

  /// Position on the command line, for a positional argument.
  final int? index;

  /// The option that passes it, for a named argument.
  final String? option;

  /// Whether the script fails without it.
  final bool required;

  /// The value used when it is not given.
  final String? defaultValue;

  /// Creates a [ScriptArgumentDto].
  const ScriptArgumentDto({
    required this.name,
    required this.index,
    required this.option,
    required this.required,
    required this.defaultValue,
  });

  /// Describes a positional [argument].
  factory ScriptArgumentDto.positional(PositionalArgument argument) =>
      ScriptArgumentDto(
        name: argument.name,
        index: argument.index,
        option: null,
        required: true,
        defaultValue: null,
      );

  /// Describes a named [argument].
  factory ScriptArgumentDto.named(ScriptArgument argument) => ScriptArgumentDto(
        name: argument.name,
        index: null,
        option: '--${argument.name}',
        required: argument.isRequired,
        defaultValue: argument.defaultValue,
      );

  /// The JSON form.
  Map<String, dynamic> toJson() => {
        'name': name,
        'index': index,
        'option': option,
        'required': required,
        'default': defaultValue,
      };
}
