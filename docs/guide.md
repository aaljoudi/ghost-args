# Ghost Args guide

[← Back to the README](../README.md)

## Other installation options

**ZIP download:** choose **Code → Download ZIP** on GitHub, extract it, then run `sh install.sh` and `exec zsh` from the extracted folder.

**Latest development version:** the README command installs a tagged release. To follow `main` instead:

```sh
curl -fsSL https://raw.githubusercontent.com/aaljoudi/ghost-args/main/install.sh | sh
```

To install another release, put its tag in both the URL and `GHOST_ARGS_REF`. To review the installer first, download `install.sh`, inspect it, then run `sh install.sh`.

Installation uses `${XDG_DATA_HOME:-$HOME/.local/share}/ghost-args` and adds a managed source block to `${ZDOTDIR:-$HOME}/.zshrc`. Existing startup files receive uniquely named backups. Repeating installation updates the plugin without duplicating the source block.

## Configure

Set the style **before** sourcing the plugin in `.zshrc`:

```zsh
SCRIPT_ARG_HINT_STYLE='fg=8'       # default: dim gray
# Or: SCRIPT_ARG_HINT_STYLE='fg=cyan'
```

The style uses Zsh's `region_highlight` format. To use a custom install or startup location:

```sh
GHOST_ARGS_INSTALL_DIR="$HOME/.local/share/ghost-args" \
GHOST_ARGS_ZSHRC="${ZDOTDIR:-$HOME}/.zshrc" \
sh install.sh
```

The install directory must be absolute and cannot contain single quotes or newlines. Use the same overrides for updates and uninstall.

With a plugin manager, add the repository the way you add any other plugin, for example `antidote` (`aaljoudi/ghost-args` in `.zsh_plugins.txt`), `zinit light aaljoudi/ghost-args`, or a clone into `$ZSH_CUSTOM/plugins/ghost-args` plus `ghost-args` in Oh My Zsh's `plugins=(...)`. These load `ghost-args.plugin.zsh`.

For manual installation, source the file directly from your checkout:

```zsh
source '/absolute/path/to/ghost-args/script-arg-hints.zsh'
```

Choose one of a plugin manager, manual loading, or the installer. Re-sourcing is supported.

## Uninstall without a download

From an existing checkout or ZIP download:

```sh
sh install.sh uninstall
exec zsh
```

Uninstall removes the managed source block and installed plugin; startup-file backups remain available. For a manual installation, remove your `source` line.

To remove a quick installation offline, delete the `# >>> ghost-args >>>` through `# <<< ghost-args <<<` block from `.zshrc`, delete the installed `script-arg-hints.zsh` file, and start a new Zsh session. Use the same path overrides for uninstall as for installation.

## Behavior and limitations

- Hints appear only at the end of the command line, for readable executable files.
- Quoted arguments count as one value; quoted executable paths may contain spaces.
- Commands on `PATH`, `~/` paths, leading environment assignments, and common redirections are supported.
- The prefixes `sudo`, `doas`, `env`, `command`, `exec`, `nohup`, `nice`, `time`, `noglob`, and `nocorrect` are skipped, along with their options. Options that take a separate value, such as `sudo -u user`, are not modeled.
- In a pipeline or `&&`/`||` list, hints follow the simple command at the cursor.
- Arguments advance as soon as you begin typing a value. Hints do not validate values or make arguments required.
- Usage metadata is positional: each whitespace-separated word after the documented command counts as an argument. Options, optional groups, variadic arguments, shell functions, aliases, interpreter prefixes such as `python script.py`, and full shell grammar are not modeled.
- Usage hints take priority over history suggestions for documented scripts. With `zsh-autosuggestions`, hints refresh after asynchronous responses and cannot be accepted into the command with arrow keys. Other commands retain normal history suggestions.
- No network calls or telemetry occur while typing. Local usage comments are read without executing scripts or evaluating substitutions. Comments containing terminal control characters are ignored.

## Troubleshooting

**No hints:** run `ghost-args-check ./your-script`. It prints the hint the script would get, or the reason it gets none (missing file, not executable, no usage comment on line 2, or a comment naming a different script). If the command is not found, start a new Zsh session and confirm the plugin source line is in your active `.zshrc`.

**Hints disappear:** move the cursor to the end of the line. After updating, start a new session with `exec zsh` to reload the plugin.

**Custom dotfiles:** set `GHOST_ARGS_ZSHRC` when installing if your configuration loads a different startup file. The installer respects `ZDOTDIR` and preserves startup-file symlinks.

**Restore configuration:** the installer prints its backup path. Review that backup and copy it back if needed; restoring an older backup also restores the other settings from that point in time.

