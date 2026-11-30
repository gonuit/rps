import 'package:rps/src/domain/domain.dart';
import 'package:rps/src/presentation/presentation.dart';

/// Runs the rps CLI with the given [args] and dependencies.
/// Returns an exit code (0 for success).
Future<int> runCli(
  List<String> args, {
  required Console console,
  required StringSink errorSink,
  required Environment environment,
  required Platform platform,
  required FileSystem fs,
  required ProjectRepository projects,
  required WorkspaceRepository workspaces,
  required Executor Function(Shell shell) createExecutor,
  UpdateChecker? updateChecker,
}) async {
  final color = !RpsArguments.disablesColor(args) && !environment.noColor;
  final out = console.withAnsi(color && environment.stdoutHasTerminal);
  final errors = Console(
    sink: errorSink,
    ansi: color && environment.stderrHasTerminal,
  );
  Future<void>? refresh;
  try {
    final arguments = RpsArguments.parse(args);
    if (shouldCheckForUpdates(environment) && updateChecker != null) {
      final notifier = UpdateNotifier(checker: updateChecker, console: errors);
      await notifier.notifyIfUpdateAvailable();
      // Runs next to the script, so it never delays it.
      refresh = notifier.refresh();
    }

    // Read only when an action needs it, so help works with a broken file.
    late final project = projects.load(fs.currentDirectoryPath);
    ScriptsSource getScriptSource() => project.scripts;

    final prompt = TerminalPrompt(out);
    late final runner = ScriptRunner(
      executor: createExecutor(project.shell(platform)),
      reporter: ConsoleRunReporter(out, errors: errors),
      prompt: prompt,
      fs: fs,
      dryRun: arguments.dryRun,
      assumeYes: arguments.yes || environment.assumeYes,
      interactive: !environment.isCI && environment.hasTerminal,
      processEnvironment: environment.variables,
    );

    switch (arguments.action) {
      case RpsAction.help:
        printHelp(out);
      case RpsAction.version:
        printVersion(out);
      case RpsAction.upgrade:
        await upgrade(out, createExecutor(Shell.of(null, platform)));
      case RpsAction.list:
        await LsCommand(
          getScriptsSource: getScriptSource,
          platform: platform,
        ).run(out, json: arguments.json);
      case RpsAction.run when arguments.all:
        await WorkspaceScriptRunner(
          runner: runner,
          continueOnError: arguments.continueOnError,
          parallel: arguments.parallel,
          workspace: workspaces.find(fs.currentDirectoryPath),
          platform: platform,
        ).run(arguments.script);
      case RpsAction.run:
        await RunCommand(
          runner: runner,
          getScriptsSource: getScriptSource,
          platform: platform,
        ).run(arguments.script);
      case RpsAction.select:
        if (environment.isCI) {
          throw RpsUsageException('No command has been matched.');
        } else if (runner.interactive) {
          await ScriptSelectionCommand(
            runner: runner,
            console: out,
            prompt: prompt,
            getScriptsSource: getScriptSource,
            platform: platform,
          ).run();
        } else {
          printHelp(out);
        }
    }
    return 0;
  } on RpsException catch (err) {
    errors.writeln('${boldRed('Error!')} ${err.message}');
    if (err is RpsUsageException) {
      errors.writeln(err.hint);
    }
    return err.exitCode;
  } catch (err) {
    errors.writeln('${boldRed('Error!')} $err');
    return ExitCodes.error;
  } finally {
    await refresh;
    await out.flush();
  }
}
