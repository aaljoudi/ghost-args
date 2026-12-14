<div align="center">

# 👻 Ghost Args

**Your scripts. Their arguments. Right where you type.**

[![Zsh](https://img.shields.io/badge/Zsh-5.3%2B-8b5cf6?style=flat-square)](docs/guide.md)
![Platforms](https://img.shields.io/badge/macOS_%C2%B7_Linux-38bdf8?style=flat-square)
[![MIT](https://img.shields.io/badge/license-MIT-34d399?style=flat-square)](LICENSE)
[![Tests](https://github.com/aaljoudi/ghost-args/actions/workflows/ci.yml/badge.svg)](https://github.com/aaljoudi/ghost-args/actions/workflows/ci.yml)

Argument hints for Zsh, made by [Abdulrahman Aljoudi (@aaljoudi)](https://github.com/aaljoudi).

</div>

![Ghost Args automatically showing argument hints while typing](assets/demo.gif)

[![Ghost Args launch video: play the 22-second video with sound](assets/launch-video.jpg)](https://github.com/aaljoudi/ghost-args/raw/main/assets/launch-video.mp4)

<p align="center"><a href="https://github.com/aaljoudi/ghost-args/raw/main/assets/launch-video.mp4">▶ Watch the 22-second launch video (MP4, with sound)</a></p>

Hints appear as dim ghost text as you type. They never become part of your command.

## ⚡ Install

```sh
curl -fsSL https://raw.githubusercontent.com/aaljoudi/ghost-args/v0.1.0/install.sh | GHOST_ARGS_REF=v0.1.0 sh
exec zsh
```

**Zsh 5.3+ · macOS & Linux · No sudo or runtime dependencies.**
Your `.zshrc` is backed up automatically. The command installs the latest release; to update, rerun the install command from the current README.

## ✨ Use it

Put a usage comment on **line 2** of any executable script:

```sh
#!/bin/sh
# ./greet <name> <greeting>
printf '%s, %s!\n' "$2" "$1"
```

Save as `greet`, run `chmod +x greet`, then type `./greet` in Zsh. The remaining arguments appear automatically—no configuration needed.

Works with quoted paths, commands on `PATH`, prefixes like `sudo` and `env`, pipelines, and common redirections. Hints are positional; they do not validate options or values.

## 🎨 Make it yours

Using a plugin manager? Point it at this repository; it loads `ghost-args.plugin.zsh`. To change the hint color, add this **before** the plugin loads in `.zshrc`:

```zsh
SCRIPT_ARG_HINT_STYLE='fg=cyan'  # default: fg=8 (gray)
```

## 🧹 Uninstall

```sh
curl -fsSL https://raw.githubusercontent.com/aaljoudi/ghost-args/v0.1.0/install.sh | sh -s -- uninstall
exec zsh
```

**No hints?** Run `ghost-args-check ./your-script` to see why. Keep the cursor at the end of the line. Usage hints appear automatically, including with `zsh-autosuggestions`.

---

[Guide & troubleshooting](docs/guide.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [Security](SECURITY.md) · [MIT license](LICENSE)
