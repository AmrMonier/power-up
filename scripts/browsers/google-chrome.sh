#!/usr/bin/env bash
# Google Chrome (stable). The .deb also registers Google's apt repo, so
# updates come through apt.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Google Chrome"
PKG=google-chrome-stable

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_update()       { apt_upgrade "$PKG" && ok "$NAME is up to date ($(pkg_version "$PKG"))"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    require_amd64 "$NAME"
    install_deb_from_url "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" google-chrome
    ok "$NAME installed"
}

run_installer "$@"
