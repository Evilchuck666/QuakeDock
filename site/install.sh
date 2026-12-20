#!/bin/sh
# Install QuakeDock on GNU/Linux or macOS with one command:
#
#   curl -fsSL https://evilchuck666.github.io/QuakeDock/install.sh | sh
#   wget -qO- https://evilchuck666.github.io/QuakeDock/install.sh | sh
#
# What it installs:
#   GNU/Linux, Arch and derivatives  the quakedock-bin AUR package, with an AUR helper
#                                    (paru, yay, pikaur, trizen) or with makepkg
#   GNU/Linux, other distributions   the QuakeDock package from PyPI with uv (and a
#                                    uv-managed Python), plus an application menu entry
#   macOS (Intel or Apple Silicon)   the release's executable as ~/Applications/QuakeDock.app
#
# Run it again to update. Windows uses install.ps1 instead.

set -eu

REPO="Evilchuck666/QuakeDock"
RELEASES="https://github.com/$REPO/releases"
AUR_PACKAGE="quakedock-bin"
AUR_REPOSITORY="https://aur.archlinux.org/$AUR_PACKAGE.git"
PYPI_PACKAGE="quakedock"
PYTHON_VERSION="3.13"
UV_INSTALLER="https://astral.sh/uv/install.sh"
MACOS_APP="$HOME/Applications/QuakeDock.app"

WORKDIR=""

# --------------------------------------------------------------------------------------
# Common helpers
# --------------------------------------------------------------------------------------

say() {
    printf '==> %s\n' "$*"
}

warn() {
    printf 'warning: %s\n' "$*" >&2
}

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

has() {
    command -v "$1" >/dev/null 2>&1
}

# download URL DEST: save a file with curl or wget, whichever the system has.
download() {
    if has curl; then
        curl -fsSL --retry 3 -o "$2" "$1"
    elif has wget; then
        wget -q -O "$2" "$1"
    else
        die "Install curl or wget first."
    fi
}

# fetch_text URL: print a small text resource.
fetch_text() {
    if has curl; then
        curl -fsSL --retry 3 "$1"
    elif has wget; then
        wget -q -O - "$1"
    else
        die "Install curl or wget first."
    fi
}

# latest_version: the version of the latest GitHub release, without the v.
# releases/latest redirects to releases/tag/vX.Y.Z. Unlike the GitHub API, that has no
# per-IP limit for anonymous requests, which shared IPs (offices, CI) run into.
latest_version() {
    if has curl; then
        tag_url=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$RELEASES/latest" 2>/dev/null) ||
            tag_url=""
        case "$tag_url" in
            */releases/tag/*)
                printf '%s' "${tag_url##*/releases/tag/}" | sed 's/^v//'
                return 0
                ;;
        esac
    fi
    fetch_text "https://api.github.com/repos/$REPO/releases/latest" |
        sed -n 's/^[[:space:]]*"tag_name":[[:space:]]*"v\{0,1\}\([^"]*\)".*/\1/p' |
        head -n 1
}

make_workdir() {
    WORKDIR=$(mktemp -d 2>/dev/null || mktemp -d -t quakedock)
    trap 'rm -rf "$WORKDIR"' EXIT
    trap 'exit 130' INT TERM
}

# When this script comes through a pipe, its stdin is the script itself, so commands
# that ask questions read the terminal instead. Without one (CI), they must not ask.
tty_available() {
    # A subshell: a failed redirection must not stop this script.
    (true </dev/tty) 2>/dev/null
}

# run_interactive COMMAND...: run a command that may ask the user something.
run_interactive() {
    if tty_available; then
        "$@" </dev/tty
    else
        "$@"
    fi
}

# confirm_flag: --noconfirm for pacman-style tools when nobody can answer.
confirm_flag() {
    if tty_available; then
        printf ''
    else
        printf '%s' '--noconfirm'
    fi
}

os_release_value() {
    [ -r /etc/os-release ] || return 0
    # shellcheck disable=SC1091
    (. /etc/os-release && eval "printf '%s' \"\${$1:-}\"")
}

# --------------------------------------------------------------------------------------
# GNU/Linux: all distributions
# --------------------------------------------------------------------------------------

# SteamCMD and the engines QuakeDock installs are x86_64 programs.
linux_require_x86_64() {
    case "$(uname -m)" in
        x86_64 | amd64) ;;
        *) die "QuakeDock needs an x86_64 PC on GNU/Linux: SteamCMD, vkQuake and ezQuake are x86_64 programs." ;;
    esac
}

linux_is_arch_based() {
    for word in $(os_release_value ID) $(os_release_value ID_LIKE); do
        [ "$word" = "arch" ] && return 0
    done
    has pacman && has makepkg
}

# --------------------------------------------------------------------------------------
# GNU/Linux: Arch Linux and derivatives (AUR package)
# --------------------------------------------------------------------------------------

# quakedock-bin needs lib32-gcc-libs for SteamCMD, a 32-bit program. Arch Linux has it
# in core; some derivatives keep it in a multilib repository that pacman.conf may leave
# disabled. This script does not edit pacman.conf.
arch_check_multilib() {
    pacman -Q lib32-gcc-libs >/dev/null 2>&1 && return 0
    pacman -Si lib32-gcc-libs >/dev/null 2>&1 && return 0
    die "$AUR_PACKAGE needs lib32-gcc-libs (SteamCMD is a 32-bit program), and no enabled" \
        "repository has it. Enable your distribution's multilib repository in" \
        "/etc/pacman.conf ([multilib], or [lib32] on Artix), run 'sudo pacman -Syu' and" \
        "run this again."
}

arch_find_aur_helper() {
    for helper in paru yay pikaur trizen; do
        if has "$helper"; then
            printf '%s' "$helper"
            return 0
        fi
    done
    return 1
}

arch_install_with_helper() {
    say "Installing $AUR_PACKAGE from the AUR with $1"
    # shellcheck disable=SC2046  # an empty flag must vanish
    run_interactive "$1" -S --needed $(confirm_flag) "$AUR_PACKAGE"
}

# arch_aur_version DIR: pkgver-pkgrel of the AUR package cloned in DIR.
arch_aur_version() {
    pkgver=$(sed -n 's/^[[:space:]]*pkgver = //p' "$1/.SRCINFO" | head -n 1)
    pkgrel=$(sed -n 's/^[[:space:]]*pkgrel = //p' "$1/.SRCINFO" | head -n 1)
    printf '%s-%s' "$pkgver" "$pkgrel"
}

arch_installed_version() {
    pacman -Q "$AUR_PACKAGE" 2>/dev/null | awk '{ print $2 }'
}

arch_install_with_makepkg() {
    say "No AUR helper found: building $AUR_PACKAGE with makepkg"
    if ! has makepkg || ! has fakeroot || ! has git; then
        say "Installing base-devel and git (makepkg and the AUR need them)"
        # shellcheck disable=SC2046
        run_interactive sudo pacman -S --needed $(confirm_flag) base-devel git
    fi
    git clone --quiet --depth 1 "$AUR_REPOSITORY" "$WORKDIR/$AUR_PACKAGE"
    if [ "$(arch_aur_version "$WORKDIR/$AUR_PACKAGE")" = "$(arch_installed_version)" ]; then
        say "$AUR_PACKAGE $(arch_installed_version) is up to date."
        return 0
    fi
    # makepkg checks the release's checksums from the AUR PKGBUILD, installs the
    # dependencies with pacman and then the package itself.
    # shellcheck disable=SC2046
    (cd "$WORKDIR/$AUR_PACKAGE" && run_interactive makepkg -si --needed $(confirm_flag))
}

arch_install() {
    if [ "$(id -u)" -eq 0 ]; then
        die "Run this as your normal user, not root: it uses sudo when it needs to."
    fi
    arch_check_multilib
    if helper=$(arch_find_aur_helper); then
        arch_install_with_helper "$helper"
    else
        arch_install_with_makepkg
    fi
    pacman -Q "$AUR_PACKAGE" >/dev/null 2>&1 || die "$AUR_PACKAGE did not get installed."
    say "Installed $(pacman -Q "$AUR_PACKAGE"), with its application menu entry and icon."
    say "Open QuakeDock from your application menu, or run: quakedock"
    say "To uninstall: sudo pacman -R $AUR_PACKAGE"
}

# --------------------------------------------------------------------------------------
# GNU/Linux: other distributions (PyPI package with uv)
# --------------------------------------------------------------------------------------

UV=""

linux_ensure_uv() {
    if has uv; then
        UV=$(command -v uv)
    elif [ -x "$HOME/.local/bin/uv" ]; then
        UV="$HOME/.local/bin/uv"
    else
        say "Installing uv (https://docs.astral.sh/uv/) to run QuakeDock on Python $PYTHON_VERSION"
        download "$UV_INSTALLER" "$WORKDIR/uv-install.sh"
        sh "$WORKDIR/uv-install.sh" --quiet </dev/null
        for candidate in "${XDG_BIN_HOME:-}/uv" "$HOME/.local/bin/uv" "$HOME/.cargo/bin/uv"; do
            if [ -x "$candidate" ]; then
                UV="$candidate"
                break
            fi
        done
        [ -n "$UV" ] || die "uv was installed, but its executable was not found."
    fi
}

linux_install_from_pypi() {
    say "Installing $PYPI_PACKAGE from PyPI with uv"
    "$UV" tool install --upgrade --python "$PYTHON_VERSION" "$PYPI_PACKAGE"
}

linux_tool_python() {
    printf '%s/%s/bin/python' "$("$UV" tool dir)" "$PYPI_PACKAGE"
}

linux_installed_version() {
    "$(linux_tool_python)" -I -c \
        "from importlib.metadata import version; print(version('$PYPI_PACKAGE'))" 2>/dev/null
}

# The icon ships inside the package, as quakedock/assets/icons; find it without
# importing the application.
linux_package_icon() {
    tool_python=$(linux_tool_python)
    [ -x "$tool_python" ] || return 1
    "$tool_python" -I -c "
import importlib.util, pathlib
spec = importlib.util.find_spec('quakedock')
print(pathlib.Path(spec.origin).parent / 'assets' / 'icons' / 'vkQuake.svg')"
}

# Quote a path for the Exec key of a .desktop file.
linux_desktop_quote() {
    printf '"%s"' "$(printf '%s' "$1" | sed 's/[\\"`$]/\\&/g')"
}

# The same entry and icon names as the AUR package (arch/quakedock.desktop); QuakeDock
# tells Wayland that its window belongs to quakedock.desktop.
linux_create_menu_entry() {
    data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
    executable="$("$UV" tool dir --bin)/quakedock"
    [ -x "$executable" ] || die "$executable is missing after the installation."

    icon_dir="$data_home/icons/hicolor/scalable/apps"
    mkdir -p "$icon_dir" "$data_home/applications"
    if icon=$(linux_package_icon) && [ -f "$icon" ]; then
        cp "$icon" "$icon_dir/quakedock.svg"
    else
        warn "Could not find QuakeDock's icon; the menu entry will use a generic one."
    fi

    cat >"$data_home/applications/quakedock.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=QuakeDock
GenericName=Quake installer and launcher
Comment=Install and play the Quake campaign and QuakeWorld multiplayer
TryExec=$executable
Exec=$(linux_desktop_quote "$executable")
Icon=quakedock
Terminal=false
Categories=Game;ActionGame;
Keywords=quake;quakeworld;vkquake;ezquake;nquake;steam;
EOF

    if has update-desktop-database; then
        update-desktop-database -q "$data_home/applications" 2>/dev/null || true
    fi
    if has gtk-update-icon-cache && [ -f "$data_home/icons/hicolor/index.theme" ]; then
        gtk-update-icon-cache -q -t "$data_home/icons/hicolor" 2>/dev/null || true
    fi
    say "Added QuakeDock to your application menu."
}

# linux_has_library TEXT: whether ldconfig lists TEXT, such as "libfuse.so.2".
linux_has_library() {
    for ldconfig in ldconfig /sbin/ldconfig /usr/sbin/ldconfig; do
        if has "$ldconfig"; then
            "$ldconfig" -p 2>/dev/null | grep -qF "$1" && return 0
            return 1
        fi
    done
    return 0 # can't tell, so don't warn
}

# SteamCMD needs the 32-bit C runtime, vkQuake and ezQuake are AppImages that need
# FUSE 2, and Qt's X11 support needs libxcb-cursor. The PyPI package can't install
# them, so only point them out.
linux_check_libraries() {
    missing_32=""
    missing_fuse=""
    missing_xcb=""
    # 64-bit libraries show up as "(libc6,x86-64)", 32-bit ones as "(libc6)".
    linux_has_library "libgcc_s.so.1 (libc6)" || missing_32=1
    linux_has_library libfuse.so.2 || missing_fuse=1
    linux_has_library libxcb-cursor.so.0 || missing_xcb=1
    [ -n "$missing_32$missing_fuse$missing_xcb" ] || return 0

    family=" $(os_release_value ID) $(os_release_value ID_LIKE) "
    case "$family" in
        *" debian "* | *" ubuntu "*)
            # Ubuntu 24.04 and Debian 13 renamed libfuse2 for the 64-bit time_t move.
            fuse="libfuse2"
            if has apt-cache && apt-cache show libfuse2t64 >/dev/null 2>&1; then
                fuse="libfuse2t64"
            fi
            command="sudo apt install${missing_32:+ lib32gcc-s1}${missing_fuse:+ $fuse}${missing_xcb:+ libxcb-cursor0}" ;;
        *" fedora "*)
            command="sudo dnf install${missing_32:+ glibc.i686 libgcc.i686}${missing_fuse:+ fuse-libs}${missing_xcb:+ xcb-util-cursor}" ;;
        *" suse "* | *" opensuse "*)
            command="sudo zypper install${missing_32:+ libgcc_s1-32bit}${missing_fuse:+ libfuse2}${missing_xcb:+ libxcb-cursor0}" ;;
        *)
            command="" ;;
    esac
    [ -z "$missing_32" ] || warn "The 32-bit C runtime is missing; SteamCMD needs it to download Quake."
    [ -z "$missing_fuse" ] || warn "FUSE 2 (libfuse.so.2) is missing; the vkQuake and ezQuake AppImages need it."
    [ -z "$missing_xcb" ] || warn "libxcb-cursor is missing; Qt needs it to open QuakeDock on X11."
    if [ -n "$command" ]; then
        warn "Install what is missing with: $command"
    else
        warn "Install what is missing with your distribution's package manager."
    fi
}

# The command lives in uv's bin folder; say so if PATH lacks it.
linux_check_path() {
    bin_dir=$("$UV" tool dir --bin)
    case ":$PATH:" in
        *":$bin_dir:"*) ;;
        *) warn "$bin_dir is not in your PATH yet. Open a new terminal, or run: $UV tool update-shell" ;;
    esac
}

linux_install_other() {
    linux_ensure_uv
    linux_install_from_pypi
    linux_create_menu_entry
    linux_check_libraries
    linux_check_path
    data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
    say "Installed QuakeDock $(linux_installed_version)."
    say "Open QuakeDock from your application menu, or run: quakedock"
    say "To uninstall: $UV tool uninstall $PYPI_PACKAGE && rm -f" \
        "$data_home/applications/quakedock.desktop" \
        "$data_home/icons/hicolor/scalable/apps/quakedock.svg"
}

# --------------------------------------------------------------------------------------
# macOS (Intel or Apple Silicon)
# --------------------------------------------------------------------------------------

# arm64 or x64. hw.optional.arm64 is 1 on Apple Silicon even when this shell runs
# under Rosetta, where uname -m says x86_64.
macos_arch() {
    if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ]; then
        printf 'arm64'
    else
        printf 'x64'
    fi
}

# macos_download_release ARCH: download, verify and extract the release package.
macos_download_release() {
    package="QuakeDock-macos-$1.zip"
    say "Downloading $package"
    download "$RELEASES/latest/download/$package" "$WORKDIR/$package"
    download "$RELEASES/latest/download/SHA256SUMS.txt" "$WORKDIR/SHA256SUMS.txt"

    expected=$(awk -v name="$package" '$2 == name || $2 == "*" name { print $1 }' "$WORKDIR/SHA256SUMS.txt")
    actual=$(shasum -a 256 "$WORKDIR/$package" | awk '{ print $1 }')
    [ -n "$expected" ] || die "SHA256SUMS.txt has no checksum for $package."
    [ "$expected" = "$actual" ] || die "Checksum mismatch for $package; try again."

    ditto -x -k "$WORKDIR/$package" "$WORKDIR/extracted"
    [ -f "$WORKDIR/extracted/QuakeDock" ] || die "$package does not contain QuakeDock."
}

# macos_create_icon VERSION ICNS: the release's 1024-pixel icon at every size macOS
# uses, made with sips and packed with iconutil (both part of macOS).
macos_create_icon() {
    png="$WORKDIR/vkQuake.png"
    iconset="$WORKDIR/quakedock.iconset"
    download "https://raw.githubusercontent.com/$REPO/v$1/assets/icons/vkQuake.png" "$png" ||
        return 1
    mkdir -p "$iconset"
    for size in 16 32 128 256 512; do
        sips -z "$size" "$size" "$png" --out "$iconset/icon_${size}x${size}.png" >/dev/null ||
            return 1
        sips -z $((size * 2)) $((size * 2)) "$png" \
            --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null || return 1
    done
    iconutil -c icns -o "$2" "$iconset"
}

# macos_create_app VERSION: wrap the executable in an .app bundle, so it shows up in
# Launchpad, Spotlight and Finder like any other application.
macos_create_app() {
    say "Installing $MACOS_APP"
    rm -rf "$MACOS_APP"
    mkdir -p "$MACOS_APP/Contents/MacOS" "$MACOS_APP/Contents/Resources"
    mv "$WORKDIR/extracted/QuakeDock" "$MACOS_APP/Contents/MacOS/QuakeDock"
    chmod 755 "$MACOS_APP/Contents/MacOS/QuakeDock"
    if ! macos_create_icon "$1" "$MACOS_APP/Contents/Resources/quakedock.icns"; then
        warn "Could not create QuakeDock's icon; the app will use a generic one."
    fi

    cat >"$MACOS_APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>QuakeDock</string>
    <key>CFBundleDisplayName</key>
    <string>QuakeDock</string>
    <key>CFBundleIdentifier</key>
    <string>io.github.evilchuck666.quakedock</string>
    <key>CFBundleExecutable</key>
    <string>QuakeDock</string>
    <key>CFBundleIconFile</key>
    <string>quakedock</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$1</string>
    <key>CFBundleVersion</key>
    <string>$1</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.action-games</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

    # Downloaded with curl, it carries no quarantine flag; clear any just in case.
    xattr -cr "$MACOS_APP" 2>/dev/null || true
    lsregister="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
    if [ -x "$lsregister" ]; then
        "$lsregister" -f "$MACOS_APP" 2>/dev/null || true
    fi
}

macos_install() {
    arch=$(macos_arch)
    version=$(latest_version) || true
    [ -n "$version" ] || die "Could not find the latest QuakeDock release."
    macos_download_release "$arch"
    macos_create_app "$version"
    say "Installed QuakeDock $version ($arch)."
    say "Open it from Launchpad, Spotlight or $MACOS_APP"
    say "To uninstall: rm -rf \"$MACOS_APP\""
}

# --------------------------------------------------------------------------------------
# Entry point
# --------------------------------------------------------------------------------------

main() {
    make_workdir
    case "$(uname -s)" in
        Linux)
            linux_require_x86_64
            if linux_is_arch_based; then
                arch_install
            else
                linux_install_other
            fi
            ;;
        Darwin)
            macos_install
            ;;
        *)
            die "This script supports GNU/Linux and macOS. On Windows, run in PowerShell:" \
                "irm https://evilchuck666.github.io/QuakeDock/install.ps1 | iex"
            ;;
    esac
}

main "$@"
