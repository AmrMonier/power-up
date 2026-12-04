#!/usr/bin/env bash
# Shared helpers for every installer script. Source it, don't run it.

red='\033[0;31m'
green='\033[0;32m'
yellow='\033[0;33m'
blue='\033[0;34m'
magenta='\033[0;35m'
cyan='\033[0;36m'
bold='\033[1m'
clear='\033[0m'

info()  { echo -e "${cyan}==>${clear} $*"; }
ok()    { echo -e "${green}✔${clear} $*"; }
warn()  { echo -e "${yellow}!${clear} $*"; }
fail()  { echo -e "${red}✘${clear} $*" >&2; exit 1; }
title() { echo -e "\n${magenta}${bold}── $* ──${clear}"; }

export DEBIAN_FRONTEND=noninteractive

apt_update()  { sudo apt-get update -qq; }
apt_install() { sudo -E apt-get install -y -qq "$@"; }

# Ubuntu codename (also correct on Ubuntu derivatives such as Pop!_OS / Mint).
os_codename() {
    # shellcheck disable=SC1091
    . /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}"
}

require_amd64() {
    [ "$(dpkg --print-architecture)" = "amd64" ] || fail "$1 is only available for amd64 (x86_64)."
}

# Download a .deb from a URL (redirects followed) and install it with apt,
# which also pulls in its dependencies.
install_deb_from_url() {
    local url=$1 name=$2 tmp
    tmp=$(mktemp -d)
    chmod 755 "$tmp"  # apt's sandbox user must be able to read the file
    info "Downloading $name"
    curl -fsSL -o "$tmp/$name.deb" "$url" || { rm -rf "$tmp"; fail "Failed to download $name"; }
    chmod 644 "$tmp/$name.deb"
    info "Installing $name"
    apt_install "$tmp/$name.deb" || { rm -rf "$tmp"; fail "Failed to install $name"; }
    rm -rf "$tmp"
}

# Append a line to ~/.bashrc and ~/.zshrc unless it is already there.
append_to_rc() {
    local line=$1 rc
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        touch "$rc"
        grep -qxF "$line" "$rc" || echo "$line" >> "$rc"
    done
}

# Docker's apt repository, shared by Docker Engine and Docker Desktop.
setup_docker_repo() {
    info "Adding Docker apt repository"
    # Remove the old-style entries written by earlier versions of power-up,
    # they conflict with the new keyring path.
    sudo rm -f /etc/apt/sources.list.d/docker.list /etc/apt/keyrings/docker.gpg
    sudo install -m 0755 -d /etc/apt/keyrings
    sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    sudo chmod a+r /etc/apt/keyrings/docker.asc
    sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(os_codename)
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc
EOF
    apt_update
}
