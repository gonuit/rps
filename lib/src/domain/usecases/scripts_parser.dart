import 'package:collection/collection.dart';
import 'package:rps/src/domain/domain.dart';

/// Parses and resolves scripts from a [ScriptsSource].
class ScriptsParser {
  /// Key for the before-hook entry.
  static const beforeKey = r'$before';

  /// Key for the after-hook entry.
  static const afterKey = r'$after';

  /// Key for the script value entry.
  static const scriptKey = r'$script';

  /// Key for the description entry.
  static const descriptionKey = r'$description';

  /// Key for the default platform script entry.
  static const defaultScriptKey = r'$default';

  /// Key for the entry with commands run one after another.
  static const stepsKey = r'$steps';

  /// Key for the entry with commands run at the same time.
  static const parallelKey = r'$parallel';

  /// Key for the named arguments entry.
  static const argsKey = r'$args';

  /// Key for the confirmation entry.
  static const confirmKey = r'$confirm';

  /// Key for the working directory entry.
  static const cwdKey = r'$cwd';

  /// Key for the environment variables entry.
  static const envKey = r'$env';

  /// Key for the env files entry.
  static const envFileKey = r'$envFile';

  /// Keys with a special meaning in a script or a group.
  static const specialKeys = {
    beforeKey,
    afterKey,
    scriptKey,
    descriptionKey,
    defaultScriptKey,
    stepsKey,
    parallelKey,
    argsKey,
    confirmKey,
    cwdKey,
    envKey,
    envFileKey,
  };

  /// Returns `true` if [key] is a reserved special key.
  static bool isSpecialKey(String key) => specialKeys.contains(key);

  final ScriptsSource _source;
  final ScriptsAnalyzer _analyzer;
  final ExecutionSettings _settings;

  /// Creates a [ScriptsParser] for the given [source].
  ///
  /// Every script starts from [settings].
  ScriptsParser({
    required ScriptsSource source,
    required Platform platform,
    ExecutionSettings settings = const ExecutionSettings(),
  })  : _source = source,
        _settings = settings,
        _analyzer = ScriptsAnalyzer(platform: platform);

  late final ScriptNode _root = _analyzer.analyze(_source.getScripts());

  ScriptNode _analyze() => _root;

  /// Lists all scripts of the scripts source.
  List<ScriptInfo> listScripts() {
    final root = _analyze();
    return _listCommands(root, Context.root(), const [], _settings).toList();
  }

  Iterable<ScriptInfo> _listCommands(
    ScriptNode node,
    Context context,
    List<String> inheritedErrors,
    ExecutionSettings parentScope,
  ) sync* {
    final errors = [...inheritedErrors, if (node.error != null) node.error!];
    final scope = parentScope.enter(node);
    switch (node) {
      case Script():
        yield ScriptInfo(
          keys: context.path,
          script: node,
          errors: errors,
          confirmation: _confirmation(node, context),
          workingDirectory: scope.cwd,
          environment: scope.env,
          envFiles: scope.envFiles,
        );
      case ScriptGroup():
        for (final MapEntry(:key, :value) in node.children.entries) {
          yield* _listCommands(value, context.next(key), errors, scope);
        }
    }
  }

  /// Whether a script or a group exists under the given [keys].
  bool contains(List<String> keys) {
    ScriptNode? node = _analyze();
    for (final key in keys) {
      node = node is ScriptGroup ? node.children[key] : null;
    }
    return node != null;
  }

  /// Returns [arguments] without the name of the `run` command, unless it
  /// is the first key of a script.
  List<String> scriptPath(List<String> arguments) {
    if (arguments.firstOrNull != 'run') return arguments;
    final rest = arguments.skip(1).toList();
    final isNestedUnderRun = rest.isNotEmpty &&
        !contains([rest.first]) &&
        contains(['run', rest.first]);
    return isNestedUnderRun ? arguments : rest;
  }

  /// Whether [arguments] start with the path of a script or a group.
  bool defines(List<String> arguments) {
    ScriptNode? node = _analyze();
    for (final key in arguments) {
      if (node is! ScriptGroup) break;
      node = node.children[key];
    }
    return node != null;
  }

  /// Resolves [arguments] into an ordered list of execution events.
  List<ExecutionEvent> resolve(List<String> arguments) {
    final root = _analyze();
    var context = Context.root();
    ScriptNode? node = root;
    var scope = _settings;
    // If command is not specified, fallback to run
    if (arguments.isEmpty) {
      node = root is ScriptGroup ? root.children['run'] : null;
      context = context.next('run');
      scope = scope.enter(root);
    }

    return _resolveNode(root, node, context, arguments, const [], scope)
        .toList();
  }

  Iterable<ExecutionEvent> _resolveNode(
    ScriptNode root,
    ScriptNode? node,
    Context context,
    List<String> arguments,
    List<String> stack,
    ExecutionSettings parentScope,
  ) sync* {
    if (node == null) {
      throw RpsUsageException(
        'Missing script. Command: "${context.basePath.join(' ')}" not found.',
      );
    }
    final error = node.error;
    if (error != null) throw RpsConfigException(error);
    final scope = parentScope.enter(node);
    if (node is Script && node.confirm) {
      yield ConfirmationRequired(
        context: context,
        message: _confirmation(node, context)!,
      );
    }

    yield* _hook(
      root,
      context,
      node.before,
      ScriptsParser.beforeKey,
      stack,
      scope,
    );

    switch (node) {
      case Script():
        final entered = _enter(stack, context.basePath.join(' '));
        final (named, positional) = _named(node, context, arguments);
        final steps = node.steps;
        final parallel = node.parallel;
        if (parallel != null) {
          _checkArguments(node, context, positional);
          yield ParallelExecuted(
            context: context,
            branches: [
              for (final (index, command) in parallel.indexed)
                ParallelBranch(
                  label: _isReference(command)
                      ? command.substring(4).trim()
                      : '${index + 1}',
                  events: _command(
                    root,
                    context: context,
                    command: command,
                    arguments: positional,
                    named: named,
                    stack: entered,
                    scope: scope,
                    step: (index + 1, parallel.length),
                  ).toList(),
                ),
            ],
          );
        } else if (steps == null) {
          yield* _command(
            root,
            context: context,
            command: node.command,
            arguments: positional,
            named: named,
            stack: entered,
            scope: scope,
          );
        } else {
          _checkArguments(node, context, positional);
          for (final (index, step) in steps.indexed) {
            yield* _command(
              root,
              context: context,
              command: step,
              arguments: positional,
              named: named,
              stack: entered,
              scope: scope,
              step: (index + 1, steps.length),
            );
          }
        }
      case ScriptGroup():
        final nextKey = arguments.firstOrNull;
        if (nextKey == null) {
          throw RpsUsageException(
            'Missing script. Command: "${context.path}" '
            'is not a full path.',
          );
        }
        final child = node.children[nextKey];
        yield* _resolveNode(
          root,
          child,
          context.next(nextKey),
          arguments.skip(1).toList(),
          stack,
          scope,
        );
    }

    yield* _hook(
      root,
      context,
      node.after,
      ScriptsParser.afterKey,
      stack,
      scope,
    );
  }

  Iterable<ExecutionEvent> _hook(
    ScriptNode root,
    Context context,
    String? command,
    String key,
    List<String> stack,
    ExecutionSettings scope,
  ) sync* {
    if (command == null) return;
    final hookContext = context.next(key);
    // arguments are not passed to the hooks
    yield* _command(
      root,
      context: hookContext,
      command: command,
      isHook: true,
      stack: _enter(stack, hookContext.basePath.join(' ')),
      scope: scope,
    );
  }

  String? _confirmation(Script script, Context context) {
    if (!script.confirm) return null;
    return script.confirmMessage ??
        'Run the script "${context.basePath.join(' ')}"?';
  }

  void _checkArguments(Script script, Context context, List<String> arguments) {
    final expected = PositionalArgument.parse(script.command).length;
    if (arguments.length <= expected) return;
    throw RpsUsageException(
      'The script "${context.basePath.join(' ')}" runs several commands, '
      'so it does not accept additional arguments: '
      '${arguments.skip(expected).join(' ')}',
    );
  }

  (Map<String, String>, List<String>) _named(
    Script script,
    Context context,
    List<String> arguments,
  ) {
    if (script.args.isEmpty) return (const {}, arguments);

    final path = context.basePath.join(' ');
    final values = {
      for (final argument in script.args)
        if (argument.defaultValue != null)
          argument.name: argument.defaultValue!,
    };
    final names = script.args.map((argument) => argument.name).toSet();
    final rest = <String>[];
    for (var i = 0; i < arguments.length; i++) {
      final argument = arguments[i];
      if (argument == '--') {
        rest.addAll(arguments.skip(i + 1));
        break;
      }
      final separator = argument.indexOf('=');
      final name = !argument.startsWith('--')
          ? null
          : argument.substring(2, separator < 0 ? null : separator);
      if (!names.contains(name)) {
        rest.add(argument);
      } else if (separator >= 0) {
        values[name!] = argument.substring(separator + 1);
      } else if (i + 1 < arguments.length) {
        values[name!] = arguments[++i];
      } else {
        throw RpsUsageException(
          'The argument "--$name" of the script "$path" needs a value.',
        );
      }
    }

    final missing = names.where((name) => !values.containsKey(name));
    if (missing.isNotEmpty) {
      throw RpsUsageException(
        'The script "$path" requires the argument(s): '
        '${missing.map((name) => '--$name').join(', ')}.',
      );
    }
    return (values, rest);
  }

  String _fill(
    String word,
    Context context,
    List<String> arguments,
    Map<String, String> named,
  ) {
    return word.replaceAllMapped(Placeholder.any, (match) {
      final index = int.tryParse(match[1]!);
      if (index == null) return named[match[1]!] ?? match[0]!;
      if (index >= arguments.length) {
        throw RpsUsageException(
          'The script "${context.basePath.join(' ')}" defines a positional '
          'argument ${match[0]}, but ${arguments.length} positional '
          'argument(s) are given.',
        );
      }
      return arguments[index];
    });
  }

  // "rps" followed by an option is a call of rps itself, not a reference.
  static bool _isReference(String command) =>
      command.startsWith('rps ') &&
      !command.substring(4).trimLeft().startsWith('-');

  List<String> _enter(List<String> stack, String path) {
    if (stack.contains(path)) {
      throw RpsConfigException(
        'Script cycle detected: ${[...stack, path].join(' → ')}',
      );
    }
    return [...stack, path];
  }

  Iterable<ExecutionEvent> _command(
    ScriptNode root, {
    required Context context,
    required String command,
    required List<String> stack,
    required ExecutionSettings scope,
    List<String>? arguments,
    Map<String, String> named = const {},
    bool isHook = false,
    (int, int)? step,
  }) sync* {
    if (!_isReference(command)) {
      yield CommandExecuted(
        command: command,
        context: context,
        arguments: arguments,
        named: named,
        isHook: isHook,
        step: step,
        settings: scope,
      );
      return;
    }

    final placeholders = PositionalArgument.parse(command, contiguous: false);
    final used = placeholders.isEmpty ? 0 : placeholders.last.index + 1;
    if (isHook && used > 0) {
      throw RpsConfigException(
        'The script "${context.basePath.join(' ')}" defines a positional '
        'argument(s), but hooks do not support positional arguments.',
      );
    }
    final words = [
      for (final word in command.substring(4).trim().split(RegExp(r'\s+')))
        _fill(word, context, arguments ?? const [], named),
    ];
    yield CommandReferenced(
      command: words.join(' '),
      context: context,
      isHook: isHook,
      step: step,
    );

    // Ref should start from root.
    yield* _resolveNode(
      root,
      root,
      context.reference(),
      step == null ? [...words, ...?arguments?.skip(used)] : words,
      stack,
      _settings,
    );
  }
}
