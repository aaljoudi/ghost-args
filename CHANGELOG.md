# Changelog

## Unreleased

- Show hints after command prefixes such as `sudo`, `env`, `nohup`, and `time`.
- Add `ghost-args-check <command>` to explain the hint a script gets, or why it gets none.
- Add `ghost-args.plugin.zsh` so Oh My Zsh, antidote, zinit, and other plugin managers can load Ghost Args directly.
- Test the minimum supported version, Zsh 5.3.1, in CI.

## 0.1.0

- Show positional argument hints from an executable script's second-line usage comment.
- Handle quoted arguments and paths, commands on PATH, home-relative paths, environment assignments, pipelines, and common redirections.
- Refresh hints automatically alongside `zsh-autosuggestions`, including asynchronous responses and matching command history, without letting suggestion acceptance insert placeholders.
- Preserve ghost text owned by other Zsh plugins and reject terminal control characters in usage metadata.
- Read at most 4 KiB of a typed executable per redraw, so large binaries on `PATH` never slow typing.
- Add user-local installation pinned to a release, startup-file backups, repeatable updates, and uninstall support.
- Add automated parsing, installation, and interactive terminal tests, including both `zsh-autosuggestions` load orders.
