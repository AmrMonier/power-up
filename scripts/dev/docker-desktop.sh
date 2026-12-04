#!/usr/bin/env bash
# Docker Desktop — always the latest release from Docker's download server.
# It brings its own engine (in a VM), Compose and Buildx; only the docker CLI
# comes from Docker's apt repo.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Docker Desktop"
PKG=docker-desktop

is_installed()    { pkg_installed "$PKG"; }
current_version() { pkg_version "$PKG"; }
do_remove()       { apt_remove "$PKG"; }

do_install() {
    require_amd64 "$NAME"

    if [ ! -e /dev/kvm ]; then
        warn "KVM is not available (/dev/kvm missing). Docker Desktop needs hardware"
        warn "virtualization enabled in the BIOS/UEFI to start."
    fi

    # Docker Desktop depends on docker-ce-cli from Docker's apt repo.
    setup_docker_repo

    # Non-GNOME desktops need gnome-terminal for Docker Desktop's terminal feature.
    if [[ "${XDG_CURRENT_DESKTOP:-}" != *GNOME* ]]; then
        apt_install gnome-terminal
    fi

    install_deb_from_url "https://desktop.docker.com/linux/main/amd64/docker-desktop-amd64.deb" docker-desktop
    ok "$NAME $(pkg_version "$PKG") installed — start it from your app menu"

    if pkg_installed docker-ce; then
        warn "Docker Engine is also installed. They run separate daemons with separate"
        warn "images and containers. Switch with: docker context use default | desktop-linux"
    fi
}
# Installing the latest .deb over an older one upgrades it.
do_update() { do_install; }

run_installer "$@"
