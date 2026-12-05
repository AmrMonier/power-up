#!/usr/bin/env bash
# Visual Studio Code (latest stable .deb). The package also adds Microsoft's
# apt repo so updates come through apt.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="VS Code"
PKG=code

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_update()       { apt_upgrade "$PKG" && ok "$NAME is up to date ($(pkg_version "$PKG"))"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    # Answer the "add Microsoft repository?" prompt in advance.
    echo "code code/add-microsoft-repo boolean true" | sudo debconf-set-selections
    local os
    case "$(dpkg --print-architecture)" in
        amd64) os=linux-deb-x64 ;;
        arm64) os=linux-deb-arm64 ;;
        *) fail "Unsupported architecture for $NAME" ;;
    esac
    install_deb_from_url "https://code.visualstudio.com/sha/download?build=stable&os=$os" vscode
    ok "$NAME installed"
}

run_installer "$@"
