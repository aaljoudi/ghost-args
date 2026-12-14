# Changelog

## 0.1.0

- Show positional argument hints from an executable script's second-line usage comment.
- Handle quoted arguments and paths, commands on PATH, home-relative paths, environment assignments, pipelines, and common redirections.
- Refresh hints automatically alongside `zsh-autosuggestions`, including asynchronous responses and matching command history, without letting suggestion acceptance insert placeholders.
- Preserve ghost text owned by other Zsh plugins and reject terminal control characters in usage metadata.
- Read at most 4 KiB of a typed executable per redraw, so large binaries on `PATH` never slow typing.
- Add user-local installation pinned to a release, startup-file backups, repeatable updates, and uninstall support.
- Add automated parsing, installation, and interactive terminal tests, including both `zsh-autosuggestions` load orders.
