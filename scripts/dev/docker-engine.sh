#!/usr/bin/env bash
# Docker Engine + Buildx + Compose plugin from Docker's official apt repo.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Docker Engine"
PKGS=(docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin)

is_installed()    { pkg_installed docker-ce; }
current_version() { pkg_version docker-ce; }

do_install() {
    info "Removing conflicting unofficial packages (if any)"
    local pkg
    for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
        sudo apt-get remove -y -qq "$pkg" > /dev/null 2>&1 || true
    done

    setup_docker_repo
    apt_install "${PKGS[@]}"
    ok "$NAME installed"

    info "Letting $USER run docker without sudo"
    sudo groupadd -f docker
    sudo usermod -aG docker "$USER"
    ok "Added $USER to the docker group (log out and back in to apply)"
    coexistence_note
}

do_update() {
    apt_upgrade "${PKGS[@]}"
    ok "$NAME is up to date ($(pkg_version docker-ce))"
}

# Images, containers and volumes in /var/lib/docker are kept.
do_remove() {
    # Docker Desktop depends on docker-ce-cli, so keep the CLI if it's installed.
    if pkg_installed docker-desktop; then
        apt_remove docker-ce containerd.io docker-buildx-plugin docker-compose-plugin
    else
        apt_remove "${PKGS[@]}"
    fi
}

coexistence_note() {
    pkg_installed docker-desktop || return 0
    warn "Docker Desktop is also installed. They run separate daemons with separate"
    warn "images and containers. Switch with: docker context use default | desktop-linux"
}

run_installer "$@"
