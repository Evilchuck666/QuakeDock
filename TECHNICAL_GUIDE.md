# QuakeDock technical guide

[Back to the project overview](README.md)

Quake installer and launcher built with **Qt6 / PySide6**. One window for the
campaign with vkQuake and multiplayer with ezQuake + nQuake, folder selection,
player settings, Steam authentication, and installation progress.

## Standalone application

The distribution package contains **Python, Qt6, TLS certificates, icons, and
configuration files in a single executable**. Users do not need to install
Python, pip, or Qt. Extract the package and open `QuakeDock` (GNU/Linux and macOS) or
`QuakeDock.exe` (Windows). No accompanying `_internal` directory is needed.

### Download for Windows

1. Open [Build Qt6 desktop on GitHub Actions](https://github.com/Evilchuck666/QuakeDock/actions/workflows/release.yaml)
   and select a successful run.
2. Under **Artifacts**, download **QuakeDock-windows-2025** (Windows x64).
   GitHub requires you to sign in to download artifacts.
3. Extract the artifact ZIP, then extract the
   `QuakeDock-windows-x64.zip` archive inside it.
4. Open **`QuakeDock.exe`**. This is the only file needed to run the GUI.

You do not need to install Python, pip, or PySide6, or run any commands.
**Code → Download ZIP** downloads the source code, not the standalone application.

### Other channels

- **Install scripts:** `site/install.sh` (GNU/Linux and macOS) and
  `site/install.ps1` (Windows), served by the project page (see
  [Quick install](README.md#-quick-install)), install the AUR package on
  Arch Linux and derivatives, the PyPI package with uv on other
  distributions, and the release executable on macOS (as
  `~/Applications/QuakeDock.app`) and Windows (in
  `%LOCALAPPDATA%\Programs\QuakeDock`, with Start menu and desktop shortcuts).
- **AUR:** [`quakedock-bin`](https://aur.archlinux.org/packages/quakedock-bin)
  installs the GNU/Linux x64 executable of each release as `/usr/bin/quakedock`,
  with a desktop entry, the icon and the system libraries it needs: Qt's X11 and
  Wayland libraries, SteamCMD's 32-bit runtime (`lib32-gcc-libs`, in the core
  repository of Arch Linux; some derivatives keep it in a multilib repository
  that must be enabled) and `fuse2` for the vkQuake and ezQuake AppImages.
  It repackages the tested release executable instead of building from source.
- **PyPI:** [`quakedock`](https://pypi.org/project/quakedock/) is a regular
  Python package (Python 3.10 or newer) that runs on the installed PySide6. Its
  wheel carries the icons, game configs, shortcut templates and engine launchers
  inside the package, as `quakedock/assets/`. Install it with
  `uv tool install quakedock` or `pipx install quakedock`.

The GUI and its installation logic are written in Python;
PyInstaller bundles the interpreter into the application using `onefile` mode.
At startup, it extracts libraries and resources to a temporary folder, which it
removes on normal shutdown. This adds startup time and requires temporary space;
on GNU/Linux, that location must allow the extracted libraries to execute.
This is a self-extracting executable, not an AppImage or a universal static binary.
Each operating system and architecture needs its own build. See the
[PyInstaller documentation](https://pyinstaller.org/en/stable/operating-mode.html).

The application installs and launches the engines directly, without requiring an
external interpreter to play from the GUI. Initial settings and icons are copied
from the bundled resources to the installation folder. The GUI is the installer's
only interface. Once installation is complete, it creates an engine shortcut that
works without Python: in the GNU/Linux application menu, on the Windows desktop, or
in `~/Applications` on macOS. The shortcut is updated when reinstalling.
Existing configuration files are preserved, except for the player fields edited
in the window.

Installation requires an Internet connection and a Steam account that owns Quake.
SteamCMD, the engines, and the game data are downloaded during installation; they
are not included in the package. Password and Steam Guard prompts appear in the
window, and responses are sent through process input, never as arguments.
QuakeDock does not save or log them; SteamCMD may retain its own Steam session.
On Windows, login uses a hidden virtual console (ConPTY) to receive password and
Steam Guard prompts. This support is included in the standalone package; no
additional Python installation or components are required.

The GUI keeps SteamCMD between installations and reuses it for both editions,
checking for updates before using it. SteamCMD is installed in
`~/.local/share/steamcmd` on GNU/Linux (or under `XDG_DATA_HOME` if set),
`%LOCALAPPDATA%/steamcmd` on Windows, and
`~/Library/Application Support/steamcmd` on macOS. When installation finishes,
cleanup removes temporary game downloads and keeps SteamCMD.

For a recognized installation, **Play** works without signing in again and lets
you select installed expansions. Settings are saved in the game's configuration
files. The folder and username are remembered through QSettings under the
`QuakeDock` organization and application names. QuakeDock starts with its own
application preferences. To reuse an existing game installation, select its
folder; game files and configuration remain in place and are detected by the GUI.

## Development and builds

### Development environment with uv

Install [uv](https://docs.astral.sh/uv/getting-started/installation/), then run
these commands from the repository root:

```sh
uv sync --locked
uv run --locked quakedock
```

`uv sync --locked` creates `.venv`, obtains Python 3.13 if needed (as selected by
`.python-version`), and installs the versions recorded in `uv.lock`. The default
environment includes the GUI dependencies and PyInstaller for local builds;
`pywinpty` is installed only on Windows. No environment activation is needed
when using `uv run`. Run the application from the checkout so its assets remain
available.

To verify the environment or build the application:

```sh
uv run --locked python -m unittest discover -s tests -v
uv run --locked quakedock --smoke-test
uv run --locked python -m PyInstaller --noconfirm scripts/QuakeDock.spec
```

On headless GNU/Linux, set `QT_QPA_PLATFORM=offscreen` for tests and the smoke test.
The native desktop libraries described below are still required; `uv` manages
Python dependencies only.

`pyproject.toml` defines the uv environment. When changing dependencies, keep
the corresponding `scripts/requirements-*.txt` entries in sync for the existing
build scripts and CI, run `uv lock`, and commit both `pyproject.toml` and
`uv.lock`. Use `uv lock --upgrade` only when intentionally updating locked versions.

### Build scripts

With `uv` installed, run the appropriate script **on the target operating system**:

| System | Command | Generated package |
| --- | --- | --- |
| GNU/Linux | `./scripts/build-linux.sh` | `dist/QuakeDock-linux-x64.tar.gz` |
| Windows PowerShell | `.\scripts\build-windows.ps1` | `dist/QuakeDock-windows-x64.zip` |
| macOS | `./scripts/build-macos.sh` | `dist/QuakeDock-macos-x64.zip` or `dist/QuakeDock-macos-arm64.zip` |

The scripts use `uv` to obtain Python 3.13 and the dependencies listed in
`scripts/requirements-build.txt` in an isolated environment. They then build the
`onefile` executable, test it from a temporary folder without the project files,
and create an archive containing only that executable. The binary is also
available directly in `dist/`. If the build or test fails, the process stops
without publishing a new archive.

You can invoke the scripts from another folder. The package architecture matches
the interpreter used to build it; the scripts do not perform cross-compilation.
On macOS, the output is a standalone binary, not an `.app`.
The end user's computer does not need `uv` or Python.

### Manual builds

Python is only required on the development/build machine (3.10 or newer;
CI uses 3.13). From the repository root:

```sh
python -m venv .venv
# Linux / macOS:
source .venv/bin/activate
# Windows PowerShell: .venv\Scripts\Activate.ps1
python -m pip install -r scripts/requirements-build.txt
python run.py
python -m PyInstaller --noconfirm scripts/QuakeDock.spec
```

In **Windows PowerShell**, to use the same Python 3.13 version as CI, install
that version on the build machine and run:

```powershell
py -3.13 -m venv .venv-build
.\.venv-build\Scripts\python.exe -m pip install -r scripts/requirements-build.txt
.\.venv-build\Scripts\python.exe -m PyInstaller --clean --noconfirm .\scripts\QuakeDock.spec
```

Installing PyInstaller alone is not enough: all dependencies must be in the same
environment used for the build. The `.spec` checks their imports and stops the
build if any are missing or cannot be loaded. This Python installation is only
needed for building; the resulting package includes the interpreter and the GUI.

The output is **`dist/QuakeDock`** on GNU/Linux and macOS or **`dist/QuakeDock.exe`**
on Windows. The `.spec` already defines `onefile` mode; use the same build command
without adding `--onefile`. The build includes Qt plugins through PyInstaller's
hooks.

On macOS, the build produces a standalone Mach-O binary that you can run with
`./dist/QuakeDock`. It does not produce an `.app`: that format is a directory,
even though Finder displays it as an application. Integration specific to an
`.app` (such as its application metadata) requires distributing that format.

If you previously built the directory format, PyInstaller replaces
`dist/QuakeDock/` with the executable when rebuilding with `--noconfirm`.
Previously downloaded packages retain their original format.

On GNU/Linux, the executable uses the desktop's `libxkbcommon` and
`libxkbcommon-x11` together. Bundling only one can crash on newer distributions
such as Artix when Qt releases its X11 keyboard state. Both must be installed
on the host (Artix/Arch packages: `libxkbcommon` and `libxkbcommon-x11`). CI also
checks standalone startup and shutdown through X11 under Xvfb.

Standalone does not mean independent of the operating system: GNU/Linux needs
Qt-compatible desktop/graphics libraries, SteamCMD's 32-bit dependencies, and
the dependencies required by AppImages (the AUR package installs them all);
macOS on Apple Silicon requires Rosetta for SteamCMD. Build on the oldest GNU/Linux
distribution you want to support; compatibility with an older glibc is not
guaranteed.
Packages for public distribution must include their dependencies' notices and
licenses. Qt/PySide6 are distributed as dynamic libraries.

### Python and AUR packages

```sh
uv build                               # wheel and source distribution in dist/
cd arch && updpkgsums && makepkg -si   # AUR package, once the release v<pkgver> exists
```

`uv build` puts `assets/cfg`, `icons`, `links` and `scripts` in the wheel under
`quakedock/assets/`. `quakedock.gui.library.assets_dir()` looks for these files
in the PyInstaller bundle, then in the installed package, then in the source
checkout (which is what an editable `uv sync` install uses). `arch/PKGBUILD`
downloads the GNU/Linux package of the release with that version, so it only
builds once the release exists. Its checksums are `SKIP` in the repository;
`updpkgsums` fills them in.

### Releases

The **Build Qt6 desktop** workflow builds, verifies, and archives the applications
for GNU/Linux x64, Windows x64, macOS Intel, and Apple Silicon. The artifacts are
unsigned packages. Every run that touches the application or its packaging also
builds the Python package: it checks it with `twine`, checks that the wheel
carries the assets, checks that `arch/PKGBUILD` has the package version, and
smoke-tests the app installed from the wheel in a clean environment.

To release, bump the version in **both** `src/quakedock/__init__.py`
(`__version__`) and `arch/PKGBUILD` (`pkgver`) first: the workflow refuses a
version that doesn't match them, or one whose tag already exists. Then run it
from `main` with the version in `MAJOR.MINOR.PATCH` format, without a leading
`v`, from the Actions tab or the command line:

```sh
gh workflow run release.yaml -R Evilchuck666/QuakeDock -f version=X.Y.Z --ref main
```

After all builds pass, it creates the version tag and publishes the four packages
and `SHA256SUMS.txt` as the latest GitHub release. Two jobs then publish the
other channels:

- **PyPI** uses Trusted Publishing: PyPI trusts this workflow file and the
  `pypi` environment, so there is no API token.
- **AUR** copies `arch/PKGBUILD` and `arch/quakedock.desktop` to the
  `quakedock-bin` package with `pkgrel=1`, fills in the checksums of the release
  just published with `updpkgsums`, builds the package to check it and
  regenerates `.SRCINFO` before pushing. It needs the `AUR_SSH_PRIVATE_KEY`
  secret, whose public key is in the maintainer's AUR account.

## Verification

```sh
PYTHONPATH=src python -m unittest discover -s tests -v
python run.py --smoke-test
```

The tests import the `quakedock` package from `src/`: `uv run` installs it, while
a plain virtual environment needs `src` on `PYTHONPATH` (in PowerShell,
`$env:PYTHONPATH = 'src'`), as CI does. `run.py` finds it on its own.
On headless GNU/Linux, prefix the commands with `QT_QPA_PLATFORM=offscreen`. To save
a window preview: `python run.py --smoke-test --screenshot preview.png`.
Also check the compiled package:

```sh
QT_QPA_PLATFORM=offscreen dist/QuakeDock --smoke-test
```

Tests use synthetic processes and files, without credentials or commercial game
downloads. Actual authentication (including Steam Guard and mobile confirmation),
native dependencies, and a real game session require manual validation on each
platform. Cancellation stops managed downloads/processes; copying or extraction
waits until the next safe checkpoint. Closing the window during installation
requests cancellation and waits for the worker thread.

See [tests/README.md](tests/README.md) for coverage of the GUI and internal
installation modules.
