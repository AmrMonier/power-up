#!/usr/bin/env bash
# VLC media player from the Ubuntu archive.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="VLC"
PKG=vlc

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_update()       { apt_upgrade "$PKG" && ok "$NAME is up to date ($(pkg_version "$PKG"))"; }
do_remove()       { apt_remove "$PKG"; }
do_install()      { apt_install "$PKG" && ok "$NAME installed"; }

run_installer "$@"
