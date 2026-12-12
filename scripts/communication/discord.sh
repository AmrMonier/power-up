#!/usr/bin/env bash
# Discord — latest .deb from Discord's download API.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Discord"
PKG=discord

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    require_amd64 "$NAME"
    install_deb_from_url "https://discord.com/api/download?platform=linux&format=deb" discord
    ok "$NAME $(pkg_version "$PKG") installed"
}
# Discord has no apt repo; installing the latest .deb over the old one upgrades it.
do_update() { do_install; }

run_installer "$@"
