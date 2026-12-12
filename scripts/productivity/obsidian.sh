#!/usr/bin/env bash
# Obsidian — the latest release's .deb from
# https://github.com/obsidianmd/obsidian-releases/releases
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Obsidian"
PKG=obsidian
REPO=obsidianmd/obsidian-releases

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_remove()       { apt_remove "$PKG"; }

# Latest release version, e.g. 1.15.1 (pre-releases are ignored).
latest_version() {
    local v
    # 1) GitHub API: the release marked "Latest" on the releases page.
    v=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null | jq -r '.tag_name // empty')
    # 2) The releases page redirects /latest to /tag/<version>.
    [ -n "$v" ] || v=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest" 2>/dev/null | sed -n 's#.*/tag/##p')
    # 3) Highest version tag in the repo (works even when the API is rate-limited).
    [ -n "$v" ] || v=$(git ls-remote --tags --refs --sort=-v:refname "https://github.com/$REPO" 'v*' 2>/dev/null \
                        | awk -F/ '{print $3}' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -1)
    [ -n "$v" ] || return 1
    echo "${v#v}"
}

do_install() {
    require_amd64 "$NAME"
    local version
    version=$(latest_version) || fail "Could not determine the latest Obsidian release"
    install_deb_from_url "https://github.com/$REPO/releases/download/v${version}/obsidian_${version}_amd64.deb" obsidian
    ok "$NAME $(pkg_version "$PKG") installed"
}

do_update() {
    local latest
    latest=$(latest_version) || fail "Could not determine the latest Obsidian release"
    if [ "$(current_version)" = "$latest" ]; then
        ok "$NAME is already the latest version ($latest)"
    else
        info "Updating $NAME $(current_version) → $latest"
        do_install
    fi
}

run_installer "$@"
