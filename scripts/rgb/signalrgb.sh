#!/usr/bin/env bash
# SignalRGB (Linux beta) — via SignalRGB's official installer, which checks
# the signing key and adds their apt repo so updates come through apt.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="SignalRGB"
PKG=signalrgb

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_update()       { apt_upgrade "$PKG" && ok "$NAME is up to date ($(pkg_version "$PKG"))"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    require_amd64 "$NAME"
    warn "SignalRGB for Linux is in beta. Its installer asks you to confirm once."
    curl -fsSL https://pkgs.signalrgb.com/install.sh | bash
    pkg_installed "$PKG" || fail "SignalRGB installation was cancelled or did not complete"
    ok "$NAME $(pkg_version "$PKG") installed"
}

run_installer "$@"
