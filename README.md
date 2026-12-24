![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/codex-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/codex-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/codex-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/codex-debian)

<h1>
   <p align="center">
     <a href="https://github.com/openai/codex"><img src="https://github.com/dariogriffo/codex-debian/blob/main/codex-logo.svg" alt="Codex CLI Logo" width="128" style="margin-right: 20px"></a>
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/codex-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>Codex CLI for Debian
   </p>
</h1>
<p align="center">
 OpenAI's Codex CLI: a coding agent that reads, edits and runs code in your terminal.
</p>

# Codex CLI for Debian

This repository contains build scripts to produce the _unofficial_ Debian and
Ubuntu packages (.deb) for the [Codex CLI](https://github.com/openai/codex/)
hosted at [deb.griffo.io](https://deb.griffo.io)

The package and the command are both called `codex`. Upstream tags the CLI
releases `rust-v<version>`; the package version drops that prefix.

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures:
- amd64 (x86_64) - All distributions above
- arm64 (aarch64) - All distributions above

Upstream only publishes Linux builds for these two architectures, so there are
no i386, armhf, armel or riscv64 packages.

One package per architecture is built and shared by every suite
(`codex_<version>-<build>~griffo_<arch>.deb`). It installs upstream's release
package (`codex-package-<target>-unknown-linux-musl.tar.gz`, the layout its own
installer uses) unchanged under `/usr/lib/codex` and links `/usr/bin/codex` to
`/usr/lib/codex/bin/codex`:

- `bin/codex`, `bin/codex-code-mode-host`, `bin/codex-exec-server`: static musl binaries
- `codex-path/rg`: the bundled ripgrep codex searches with
- `codex-resources/bwrap`: the bundled bubblewrap, used only when none is on `PATH`
- `codex-resources/voice`: the voice runtime (GStreamer, GLib and Opus libraries
  linked against glibc 2.28 or later, with their licences and source references)

The package depends on `libc6 (>= 2.28)` (for the voice runtime) and on
`bubblewrap`: codex runs commands inside a bubblewrap sandbox and prefers the
system's `/usr/bin/bwrap`, which on Ubuntu comes with the AppArmor profile that
lets it create user namespaces. `git` is recommended.

Updates come through apt. A codex installed this way has no self-update
command; it may still mention a newer upstream release at startup until the
mirror publishes it (`check_for_update_on_startup = false` in
`~/.codex/config.toml` turns that notice off).

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the Codex source code, see
[openai/codex](https://github.com/openai/codex/).

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-codex-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-codex-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/codex-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y codex
```

### Manual Installation

1. Download the .deb package for your architecture from
   the [Releases](https://github.com/dariogriffo/codex-debian/releases) page.
2. Install it with apt, so the dependencies are pulled in.

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

### Build for single architecture
```sh
./build.sh <codex_version> <build_version> <architecture>
# Example: ./build.sh 0.180.0 1 arm64
```

### Build for all architectures
```sh
./build.sh <codex_version> <build_version> all
# Example: ./build.sh 0.180.0 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64)

## Disclaimer

- This repo is not open for issues related to Codex. This repo is only for _unofficial_ Debian packaging.
- Codex is developed by OpenAI. This packaging is not affiliated with or endorsed by OpenAI.
