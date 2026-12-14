# Publishing a release

1. Run the commands in CONTRIBUTING.md and confirm the Linux and macOS CI jobs pass on `main`.
2. Move the changelog's **Unreleased** entries under the new version heading.
3. Update the version tag in the README's install and uninstall commands (both the URL and `GHOST_ARGS_REF`).
4. Commit, tag the commit `vX.Y.Z`, and push `main` and the tag.
5. Create a GitHub release from the tag using the changelog entry. GitHub provides the source archives; no build is required.
6. Run the README install command in a disposable home directory, try the README example, then uninstall.

Never upload startup files or test output containing private paths. Keep the README pinned to a tag so the installer and the plugin it downloads always come from the same reviewed release.
