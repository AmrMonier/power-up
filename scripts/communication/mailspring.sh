#!/usr/bin/env bash
# Mailspring — latest .deb from Mailspring's update server.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Mailspring"
PKG=mailspring

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    require_amd64 "$NAME"
    install_deb_from_url "https://updates.getmailspring.com/download?platform=linuxDeb" mailspring
    ok "$NAME $(pkg_version "$PKG") installed"
}
# Installing the latest .deb over an older one upgrades it.
do_update() { do_install; }

run_installer "$@"
