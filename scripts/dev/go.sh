#!/usr/bin/env bash
# Go — latest release from go.dev, installed to /usr/local/go as the official
# instructions describe.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Go"
GO=/usr/local/go/bin/go

is_installed()    { [ -x "$GO" ]; }
current_version() { "$GO" version | awk '{print $3}' | sed 's/^go//'; }
latest_version()  { curl -fsSL 'https://go.dev/VERSION?m=text' | head -1; }  # e.g. go1.27.4

do_install() {
    local version arch tmp
    version=$(latest_version)
    [ -n "$version" ] || fail "Could not determine the latest Go version"
    case "$(dpkg --print-architecture)" in
        amd64) arch=amd64 ;;
        arm64) arch=arm64 ;;
        *) fail "Unsupported architecture for Go" ;;
    esac

    tmp=$(mktemp -d)
    info "Downloading $version"
    curl -fsSL -o "$tmp/go.tar.gz" "https://go.dev/dl/${version}.linux-${arch}.tar.gz"
    # Go must not be unpacked over an older install, so replace it entirely.
    sudo rm -rf /usr/local/go
    sudo tar -C /usr/local -xzf "$tmp/go.tar.gz"
    rm -rf "$tmp"

    append_to_rc 'export PATH="$PATH:/usr/local/go/bin:$HOME/go/bin"'
    ok "Go $(current_version) installed"
}

do_update() {
    local latest
    latest=$(latest_version)
    if [ "go$(current_version)" = "$latest" ]; then
        ok "Go is already the latest version ($(current_version))"
    else
        do_install
    fi
}

do_remove() { sudo rm -rf /usr/local/go; }

run_installer "$@"
