#!/usr/bin/env bash
# Sublime Text from Sublime HQ's official apt repository (stable channel).
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Sublime Text"
PKG=sublime-text

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_update()       { apt_upgrade "$PKG" && ok "$NAME is up to date ($(pkg_version "$PKG"))"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.sublimetext.com/sublimehq-pub.gpg | sudo tee /etc/apt/keyrings/sublimehq-pub.asc > /dev/null
    printf 'Types: deb\nURIs: https://download.sublimetext.com/\nSuites: apt/stable/\nSigned-By: /etc/apt/keyrings/sublimehq-pub.asc\n' \
        | sudo tee /etc/apt/sources.list.d/sublime-text.sources > /dev/null
    apt_update
    apt_install "$PKG"
    ok "$NAME installed"
}

run_installer "$@"
