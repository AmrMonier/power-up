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

# ── Package checks ────────────────────────────────────────────────────────────
pkg_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q "install ok installed"; }
pkg_version()   { dpkg-query -W -f='${Version}' "$1" 2>/dev/null; }
apt_upgrade()   { apt_update; sudo -E apt-get install -y -qq --only-upgrade "$@"; }
apt_remove()    { sudo -E apt-get remove -y -qq "$@"; }

# version_ge 1.99.0 1.98 → true when $1 >= $2
version_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]; }

has_fn() { declare -F "$1" > /dev/null; }

# ── Installer interface ───────────────────────────────────────────────────────
# Every installer script sets NAME, defines these functions and ends with
# `run_installer "$@"`:
#   do_install       required
#   is_installed     optional — without it the script always installs
#   current_version  optional — shown when asking about an existing install
#   do_update        optional — enables the "update" choice
#   do_remove        optional — run before reinstalling
#
# The first argument picks the action:
#   (none)/auto  ask what to do if already installed, otherwise install
#   install | update | reinstall | skip
#   status       exit 0 if installed      version     print installed version
#   can-update   exit 0 if update works

# Ask what to do with software that is already installed.
# Prints update | reinstall | skip (the menu itself draws on the terminal).
ask_existing_action() {
    local name=$1 version=$2 can_update=$3 choice
    local title="${name} is already installed${version:+ (${version})}. What should happen?"
    if [ "$can_update" = yes ]; then
        choice=$(choose_one "$title" 0 "Update to the latest version" "Remove & reinstall" "Skip — leave it as it is") || choice=2
        case "$choice" in 0) echo update ;; 1) echo reinstall ;; *) echo skip ;; esac
    else
        choice=$(choose_one "$title" 1 "Remove & reinstall" "Skip — leave it as it is") || choice=1
        case "$choice" in 0) echo reinstall ;; *) echo skip ;; esac
    fi
}

run_installer() {
    local action=${1:-auto}
    case "$action" in
        status)     has_fn is_installed && is_installed ;;
        version)    has_fn current_version && current_version ;;
        can-update) has_fn do_update ;;
        install)    title "$NAME"; do_install ;;
        update)     title "Updating $NAME"; do_update ;;
        reinstall)
            title "Reinstalling $NAME"
            if has_fn do_remove; then info "Removing $NAME"; do_remove; fi
            do_install
            ;;
        skip)       ok "Skipping $NAME" ;;
        auto)
            if has_fn is_installed && is_installed; then
                local can_update=""
                has_fn do_update && can_update=yes
                run_installer "$(ask_existing_action "$NAME" "$(current_version 2>/dev/null || true)" "$can_update")"
            else
                run_installer install
            fi
            ;;
        *) fail "Unknown action: $action" ;;
    esac
}

# Path of another installer script, for dependencies (e.g. Laravel → Rust).
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Make sure a dependency is installed: install it if missing, otherwise leave it.
ensure_installed() {
    local script="$SCRIPTS_DIR/$1"
    if bash "$script" status; then
        ok "$(basename "$1" .sh) already installed"
    else
        bash "$script" install
    fi
}

# Interactive arrow-key menus (choose_one / choose_many / menu_run).
source "$(dirname "${BASH_SOURCE[0]}")/menu.sh"
