import 'package:rps/rps.dart';
import 'package:rps/src/cli/arguments.dart';
import 'package:rps/src/cli/cli_options/help.dart';
import 'package:rps/src/cli/cli_options/upgrade.dart';
import 'package:rps/src/cli/cli_options/version.dart';
import 'package:rps/src/cli/commands/list.dart';
import 'package:rps/src/cli/commands/script_selection.dart';
import 'package:rps/src/config/rps_config.dart';
import 'package:rps/src/models/rps_yaml_data.dart';
import 'package:rps/src/update_check/clock.dart';
import 'package:rps/src/update_check/update_notifier.dart';
import 'package:rps/src/utils/environment.dart';

/// Runs the rps CLI with the given [args] and dependencies.
/// Returns an exit code (0 for success).
Future<int> runCli(
  List<String> args, {
  required Console console,
  required StringSink errorSink,
  required Environment environment,
  required Platform platform,
  required FileSystem fs,
  required Clock clock,
  Executor? executor,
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
    final stateDirectory = environment.stateDirectory;
    if (shouldCheckForUpdates(environment) && stateDirectory != null) {
      final notifier = UpdateNotifier.forRps(
        config: RpsConfig.load(stateDirectory, fs: fs),
        console: errors,
        clock: clock,
      );
      await notifier.notifyIfUpdateAvailable();
      // Runs next to the script, so it never delays it.
      refresh = notifier.refresh();
    }

    final cur = fs.currentDirectoryPath;
    // Read only when an action needs it, so help works with a broken file.
    late final RpsYaml? rpsYaml =
        RpsYaml.exists(cur, fs: fs) ? RpsYaml.load(cur, fs: fs) : null;
    late final config = rpsYaml?.data ?? const RpsYamlData();

    ScriptsSource getScriptSource() {
      if (rpsYaml != null && rpsYaml.hasScripts) {
        return rpsYaml;
      } else {
        return Pubspec.load(cur, fs: fs);
      }
    }

    late final shell = Shell.of(config.getInterpreter(platform), platform);
    late final runner = ScriptRunner(
      executor: executor ?? Executor(shell: shell),
      console: out,
      errors: errors,
      dryRun: arguments.dryRun,
      assumeYes: arguments.yes || environment.assumeYes,
      interactive: !environment.isCI && environment.hasTerminal,
      prompt: TerminalPrompt(out),
      fs: fs,
    );

    switch (arguments.action) {
      case RpsAction.help:
        printHelp(out);
      case RpsAction.version:
        printVersion(out);
      case RpsAction.upgrade:
        await upgrade(out, platform);
      case RpsAction.list:
        await LsCommand(
          getScriptsSource: getScriptSource,
          platform: platform,
        ).run(out, json: arguments.json);
      case RpsAction.run when arguments.all:
        await RunAllCommand(
          runner: runner,
          continueOnError: arguments.continueOnError,
          parallel: arguments.parallel,
          workspace: Workspace.find(fs),
          fs: fs,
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
