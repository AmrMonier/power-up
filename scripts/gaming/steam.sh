#!/usr/bin/env bash
# Steam — Valve's official .deb. It adds Valve's apt repo, so the launcher
# updates through apt; the Steam client then keeps itself up to date.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Steam"
PKG=steam-launcher

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_remove()       { apt_remove "$PKG"; }

do_update() {
    apt_upgrade "$PKG" steam-libs-amd64 "steam-libs-i386:i386" || apt_upgrade "$PKG"
    ok "$NAME launcher is up to date ($(pkg_version "$PKG")); the client updates itself on start"
}

do_install() {
    require_amd64 "$NAME"
    # Most games and the Steam runtime need 32-bit libraries.
    if ! dpkg --print-foreign-architectures | grep -qx i386; then
        info "Enabling 32-bit (i386) packages"
        sudo dpkg --add-architecture i386
    fi
    apt_update
    install_deb_from_url "https://repo.steampowered.com/steam/archive/precise/steam_latest.deb" steam

    # Install the 32/64-bit runtime libraries now so Steam's first start doesn't
    # stop to ask for them in a terminal.
    apt_update
    apt_install steam-libs-amd64 "steam-libs-i386:i386" \
        || warn "Couldn't preinstall Steam's libraries; Steam will offer to install them on first start"
    ok "$NAME installed — start it from your app menu to finish setup"
}

run_installer "$@"
