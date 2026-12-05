#!/usr/bin/env bash
# Ghostty terminal. Ghostty has no official Ubuntu package, so this uses the
# community-maintained .deb builds from https://github.com/mkasberg/ghostty-ubuntu
# (Ubuntu 24.04+ / Debian 13+). Its installer always fetches the latest release.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Ghostty"
PKG=ghostty

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/mkasberg/ghostty-ubuntu/HEAD/install.sh)"
    ok "$NAME $(pkg_version "$PKG") installed"
}
# The same installer upgrades an existing install.
do_update() { do_install; }

run_installer "$@"
