# Migrating to rps 0.12

This guide covers everything that changed since 0.11, the last stable release before the 0.12 betas. Most projects need no changes. Run `rps ls` after upgrading: it reports every script that needs attention.

## Check your scripts

### Positional arguments are quoted

`${0}`, `${1}` and so on are now passed to the command as one literal argument each, the same way as arguments added at the end and named arguments. Spaces and characters such as `;`, `&` or `*` in an argument no longer change the command.

```yaml
scripts:
  greet: echo ${0}
```

`rps greet "a b"` runs `echo 'a b'`. Before 0.12 it ran `echo a b`.

- Quotes written directly around a placeholder, `"${0}"` or `'${0}'`, keep working: they are replaced together with it.
- A placeholder inside a longer quoted text, such as `"Hello ${0}"`, now gets its own quotes inside yours. Move it out of the quotes: `"Hello "${0}`.
- A script that relied on the shell expanding the argument, for example passing `"*.dart"` or `$HOME` through `${0}`, now receives the text as it is.

### Stricter script definitions

These mistakes were ignored before and are now reported by `rps ls` and when the script runs (exit code `78`):

- A key that starts with `$` and is not known to rps, such as a misspelled `$descripton`.
- `$before`, `$after` or `$description` that is not a text.
- An unknown key inside a platform specific `$script`, such as `$linx`. The supported keys are `$windows`, `$linux`, `$macos` and `$default`.
- `$default` outside of `$script`.
- Other scripts nested inside a script, next to its `$script`, `$steps` or `$parallel`.
- An unknown key in `rps.yaml`. Before, a misspelled `scripts` key silently switched rps to the scripts from `pubspec.yaml`.

### References

- `rps` followed by an option, such as `rps --all test`, starts rps itself. Before it was read as a reference to a script named `--all` and failed.
- A positional placeholder in a reference is now filled: with `gb: rps build ${0}`, `rps gb apk` runs `build apk`.

### Windows

- The `cmd` interpreter is removed. Scripts always run in PowerShell, and `interpreter: cmd` in `rps.yaml` is a configuration error. Remove the key and replace `cmd` only commands, for example `rd /s /q build` with `Remove-Item -Recurse -Force build`.
- A program that fails inside a script now ends rps with the exit code of that program. Before, PowerShell reported every failure as `1`.

## Check your tooling

### Exit codes

| Code | Meaning | Before 0.12 |
| --- | --- | --- |
| `64` | The script does not exist, an argument is missing or not accepted, an option is unknown, or a script needs `--yes`. | `1` |
| `78` | `pubspec.yaml` or `rps.yaml` is missing or invalid, or a script is defined incorrectly. | `1` |
| `130` | The script was interrupted with Ctrl-C. | `137` |

The exit code of a failed script is passed through as before.

### Options

- An unknown option before the script name, such as `rps --foo build`, is an error. Options for your script go after its name.
- `rps ls` rejects unknown options.

### Output

- Colors, the update notice and the script menu appear only in a terminal. Output piped to a file or another program has no color codes.
- The update notice is printed to the error output and no longer delays the script. It is checked in the background and shown on the next run.
- When an AI coding agent starts rps, the output of a command is shown only when the command fails, and the command has no terminal and no input. `--no-quiet` or `RPS_QUIET=0` brings the full output back; `RPS_AGENT=0` turns the detection off.
- `rps ls` starts with `Scripts:` instead of `Commands:`. For tools, use `rps ls --json`, which is stable.

### Dart API

rps is a command line tool. `package:rps/rps.dart` now exports only `runRps`, which starts the tool with the given arguments. The classes exported before (`ScriptsParser`, `RunCommand`, `Pubspec` and others) are internal. To read the scripts of a project from another program, run `rps ls --json`.

### Requirements

- Dart SDK 3.3 or newer.
- No native library is used any more, so rps runs on every desktop platform supported by the Dart SDK.
