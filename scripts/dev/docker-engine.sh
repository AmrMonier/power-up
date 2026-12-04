#!/usr/bin/env bash
# Docker Engine + Buildx + Compose plugin from Docker's official apt repo.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Docker Engine"

info "Removing conflicting unofficial packages (if any)"
for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
    sudo apt-get remove -y -qq "$pkg" > /dev/null 2>&1 || true
done

setup_docker_repo
apt_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
ok "Docker Engine installed"

info "Letting $USER run docker without sudo"
sudo groupadd -f docker
sudo usermod -aG docker "$USER"
ok "Added $USER to the docker group (log out and back in to apply)"
