#!/usr/bin/env bash
# Postman — latest release tarball from Postman's download server, installed
# to /opt/Postman with a launcher and app-menu entry.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Postman"
DIR=/opt/Postman

is_installed() { [ -x "$DIR/Postman" ]; }

do_remove() {
    sudo rm -rf "$DIR" /usr/local/bin/postman /usr/share/applications/postman.desktop
}

do_install() {
    require_amd64 "$NAME"
    local tmp
    tmp=$(mktemp -d)
    info "Downloading Postman"
    curl -fsSL -o "$tmp/postman.tar.gz" https://dl.pstmn.io/download/latest/linux_64

    info "Installing to $DIR"
    sudo rm -rf "$DIR"
    sudo tar -xzf "$tmp/postman.tar.gz" -C /opt
    rm -rf "$tmp"

    sudo ln -sf "$DIR/Postman" /usr/local/bin/postman
    sudo tee /usr/share/applications/postman.desktop > /dev/null <<DESKTOP
[Desktop Entry]
Type=Application
Name=Postman
Comment=API Development Environment
Exec=$DIR/Postman %U
Icon=$DIR/app/resources/app/assets/icon.png
Terminal=false
Categories=Development;
DESKTOP
    ok "$NAME installed"
}
# Replacing /opt/Postman with the latest tarball is the update.
do_update() { do_install; }

run_installer "$@"
