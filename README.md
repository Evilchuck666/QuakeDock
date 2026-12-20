# 🎮 QuakeDock

![Platform](https://img.shields.io/badge/platform-GNU%2FLinux%20%7C%20Windows%20%7C%20macOS-blue)
![Python](https://img.shields.io/badge/python-%3E%3D3.10-blue)
![PySide6](https://img.shields.io/badge/PySide6-%3E%3D6.8-blue)
![Requires](https://img.shields.io/badge/requires-Quake%20on%20Steam-blue)
[![License](https://img.shields.io/badge/license-GPLv3-green)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/Evilchuck666/QuakeDock?label=download&sort=semver)](https://github.com/Evilchuck666/QuakeDock/releases/latest)
[![Build and tests](https://github.com/Evilchuck666/QuakeDock/actions/workflows/release.yaml/badge.svg?branch=main)](https://github.com/Evilchuck666/QuakeDock/actions/workflows/release.yaml)

**Back to the beginning.**

QuakeDock is a desktop installer and launcher for Quake. It brings the campaign
and multiplayer into one window, helping you download the game, set up an engine,
and start playing on GNU/Linux, Windows or macOS.

🌐 **Website:** https://evilchuck666.github.io/QuakeDock/

<!-- SCREENSHOTS:START -->
## 📸 Screenshots

![QuakeDock campaign setup with vkQuake](site/assets/screenshots/campaign.png)

*The application before installation, captured with isolated settings.*
[See the multiplayer setup](site/assets/screenshots/multiplayer.png).

<!-- SCREENSHOTS:END -->

## 🧩 Why QuakeDock?

Getting Quake ready to play can involve several separate tasks: downloading your
Steam copy, choosing an engine, putting files in the right folders, and editing
configuration files.

QuakeDock brings those steps together. Choose how you want to play, pick an
installation folder, and let the application handle the downloads and setup.
You can adjust your player settings and launch the game from the same window.

## ✨ Features

- Downloads the game through Steam and installs the engine for your chosen experience.
- Guides you through Steam login and Steam Guard in the application.
- Lets you set your player name, mouse sensitivity, and multiplayer preferences.
- Shows installation progress and an activity log.
- Preserves existing configuration files, apart from the player settings you edit.
- Creates a shortcut and lets you launch an installed game without signing in again.

### ⚔️ Two ways to play

| Experience | What you get |
| --- | --- |
| **Campaign** | Quake and its expansions with **vkQuake**. |
| **Multiplayer** | QuakeWorld with **ezQuake**, plus **nQuake** content and addons. |

## 📥 Download

### ⚡ Quick install

One command installs the latest QuakeDock and adds it to your application menu.

**GNU/Linux and macOS**, in a terminal:

```bash
curl -fsSL https://evilchuck666.github.io/QuakeDock/install.sh | sh
# or: wget -qO- https://evilchuck666.github.io/QuakeDock/install.sh | sh
```

**Windows**, in PowerShell:

```powershell
irm https://evilchuck666.github.io/QuakeDock/install.ps1 | iex
```

What the scripts install:

- **Arch Linux and derivatives:** the `quakedock-bin` AUR package, with your
  AUR helper (paru, yay, pikaur or trizen) or with `makepkg`.
- **Other GNU/Linux distributions:** the PyPI package with
  [uv](https://docs.astral.sh/uv/), which also provides Python 3.13, plus a
  menu entry. If a system library that QuakeDock needs is missing, the script
  tells you how to install it.
- **macOS:** `QuakeDock.app` in your `Applications` folder, for Intel or Apple
  Silicon.
- **Windows:** `QuakeDock.exe` in `%LOCALAPPDATA%\Programs\QuakeDock`, with
  shortcuts in the Start menu and on the desktop.

Run the command again to update. You can read
[install.sh](site/install.sh) and [install.ps1](site/install.ps1) before
running them.

### 📦 Manual download

| Platform | Latest stable release |
| --- | --- |
| GNU/Linux x64 | [Download](https://github.com/Evilchuck666/QuakeDock/releases/latest/download/QuakeDock-linux-x64.tar.gz) |
| Windows x64 | [Download](https://github.com/Evilchuck666/QuakeDock/releases/latest/download/QuakeDock-windows-x64.zip) |
| macOS Intel | [Download](https://github.com/Evilchuck666/QuakeDock/releases/latest/download/QuakeDock-macos-x64.zip) |
| macOS Apple Silicon | [Download](https://github.com/Evilchuck666/QuakeDock/releases/latest/download/QuakeDock-macos-arm64.zip) |

[Release notes](https://github.com/Evilchuck666/QuakeDock/releases/latest) · [SHA256SUMS.txt](https://github.com/Evilchuck666/QuakeDock/releases/latest/download/SHA256SUMS.txt)

The packages are not signed, so macOS Gatekeeper and Windows SmartScreen warn
the first time you open them.

### 🏹 Arch Linux (AUR)

QuakeDock is in the AUR as
[quakedock-bin](https://aur.archlinux.org/packages/quakedock-bin): the same
single executable, with a desktop entry, an icon and the libraries it needs.

```bash
yay -S quakedock-bin     # or: paru -S quakedock-bin
```

### 🐍 PyPI

QuakeDock is also on [PyPI](https://pypi.org/project/quakedock/). It needs
Python 3.10 or newer:

```bash
uv tool install quakedock     # or: pipx install quakedock
quakedock
```

## 🚀 Getting started

1. Install QuakeDock with the [quick install](#-quick-install) command,
   download the package for your system from the
   [latest release](https://github.com/Evilchuck666/QuakeDock/releases/latest),
   or install it from the AUR or PyPI (see above).
2. Open **QuakeDock** from your application menu, Launchpad or Start menu if
   you used the install script. Otherwise, extract the package and open
   **QuakeDock** (`QuakeDock.exe` on Windows), or run `quakedock` if you
   installed it from the AUR or PyPI.
3. Choose **Campaign** or **Multiplayer**, select a folder, and enter your Steam
   username and player name.
4. Start the installation and follow any Steam authentication prompts.
5. Once installation finishes, select **Play**. For the campaign, you can also
   choose an installed expansion.

## 📋 Requirements

- A **Steam account that owns Quake**.
- An **Internet connection** for installation and enough disk space for the game.
- A compatible **GNU/Linux, Windows or macOS** system. Platform requirements are
  explained in the [technical guide](TECHNICAL_GUIDE.md); the AUR package
  installs the ones for Arch Linux.

The standalone application includes its own Python and Qt runtime, so you do not
need to install them yourself. SteamCMD, the engines, and the game data are
downloaded during setup.

## 🔐 Your Steam account

Your password and Steam Guard responses are sent to SteamCMD. QuakeDock does
not save or log them. SteamCMD may retain its own session for future installations.

## 📚 Learn more

To develop from a source checkout, install [uv](https://docs.astral.sh/uv/getting-started/installation/)
and run from the repository root:

```sh
uv sync --locked
uv run --locked quakedock
```

This creates `.venv` with Python 3.13 and the locked development dependencies.
See the technical guide for native system requirements and verification.

- [Technical guide](TECHNICAL_GUIDE.md): detailed installation information,
  platform requirements, building from source, and verification.
- [Testing guide](tests/README.md): test coverage and how to run the checks.

Built with **Qt6 / PySide6**, using **SteamCMD**, **vkQuake**, **ezQuake**, and
**nQuake** to bring the pieces together.

## ⚖️ License

QuakeDock is free software released under the **GNU General Public License v3.0** (GPL-3.0). See [LICENSE](LICENSE).
