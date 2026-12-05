#!/usr/bin/env bash
# VSCodium — the open-source build of VS Code without Microsoft's telemetry,
# from the official VSCodium apt repository (amd64 and arm64).
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="VSCodium"
PKG=codium

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_update()       { apt_upgrade "$PKG" && ok "$NAME is up to date ($(pkg_version "$PKG"))"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    curl -fsSL https://gitlab.com/paulcarroty/vscodium-deb-rpm-repo/raw/master/pub.gpg \
        | gpg --dearmor | sudo dd of=/usr/share/keyrings/vscodium-archive-keyring.gpg status=none
    printf 'Types: deb\nURIs: https://download.vscodium.com/debs\nSuites: vscodium\nComponents: main\nArchitectures: amd64 arm64\nSigned-by: /usr/share/keyrings/vscodium-archive-keyring.gpg\n' \
        | sudo tee /etc/apt/sources.list.d/vscodium.sources > /dev/null
    apt_update
    apt_install "$PKG"
    ok "$NAME installed — start it with 'codium' or from your app menu"
}

run_installer "$@"
