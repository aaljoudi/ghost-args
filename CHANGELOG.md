# Changelog

## Unreleased

- Refresh hints automatically alongside `zsh-autosuggestions`, including asynchronous responses and matching command history.
- Prevent suggestion acceptance from inserting argument placeholders into commands.
- Add interactive regression coverage for both plugin load orders.
- Read at most 4 KiB of a typed executable per redraw, so large binaries on `PATH` no longer slow typing.
- Pin the README installer and the plugin it downloads to the same reviewed commit.

## 0.1.0

- Show positional argument hints from an executable script's second-line usage comment.
- Handle quoted arguments and paths, commands on PATH, home-relative paths, environment assignments, pipelines, and common redirections.
- Preserve ghost text owned by other Zsh plugins and reject terminal control characters in usage metadata.
- Add user-local installation, startup-file backups, repeatable updates, and uninstall support.
- Add automated parsing, installation, and interactive terminal tests.
