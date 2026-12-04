#!/usr/bin/env bash
# Brave Browser from Brave's official apt repository.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Brave"
PKG=brave-browser

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_update()       { apt_upgrade "$PKG" && ok "$NAME is up to date ($(pkg_version "$PKG"))"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    # Old-style source written by earlier versions of power-up.
    sudo rm -f /etc/apt/sources.list.d/brave-browser-release.list
    sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
        https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
    sudo curl -fsSLo /etc/apt/sources.list.d/brave-browser-release.sources \
        https://brave-browser-apt-release.s3.brave.com/brave-browser.sources
    apt_update
    apt_install "$PKG"
    ok "$NAME installed"
}

run_installer "$@"
