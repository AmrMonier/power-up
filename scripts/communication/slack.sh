#!/usr/bin/env bash
# Slack — asks Slack's release API for the latest .deb and installs it.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Slack"
PKG=slack-desktop

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    require_amd64 "$NAME"
    local url
    url=$(curl -fsSL "https://slack.com/api/desktop.latestRelease?arch=x64&variant=deb" | jq -r '.download_url // empty')
    [ -n "$url" ] || fail "Could not find the latest Slack download"
    install_deb_from_url "$url" slack
    ok "$NAME $(pkg_version "$PKG") installed"
}
# Installing the latest .deb over an older one upgrades it.
do_update() { do_install; }

run_installer "$@"
