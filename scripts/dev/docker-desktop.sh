#!/usr/bin/env bash
# Docker Desktop — always the latest release from Docker's download server.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Docker Desktop"
require_amd64 "Docker Desktop"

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
ok "Docker Desktop installed — start it from your app menu"
