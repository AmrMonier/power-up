#!/usr/bin/env bash
# DBeaver Community Edition from DBeaver's official apt repository.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="DBeaver CE"
PKG=dbeaver-ce

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_update()       { apt_upgrade "$PKG" && ok "$NAME is up to date ($(pkg_version "$PKG"))"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    curl -fsSL https://dbeaver.io/debs/dbeaver.gpg.key | sudo gpg --dearmor --yes -o /usr/share/keyrings/dbeaver.gpg.key
    echo "deb [signed-by=/usr/share/keyrings/dbeaver.gpg.key] https://dbeaver.io/debs/dbeaver-ce /" \
        | sudo tee /etc/apt/sources.list.d/dbeaver.list > /dev/null
    apt_update
    apt_install "$PKG"
    ok "$NAME installed"
}

run_installer "$@"
