#!/usr/bin/env bash
# Postman — latest release tarball from Postman's download server, installed
# to /opt/Postman with a launcher and app-menu entry.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Postman"
require_amd64 "Postman"

tmp=$(mktemp -d)
info "Downloading Postman"
curl -fsSL -o "$tmp/postman.tar.gz" https://dl.pstmn.io/download/latest/linux_64

info "Installing to /opt/Postman"
sudo rm -rf /opt/Postman
sudo tar -xzf "$tmp/postman.tar.gz" -C /opt
rm -rf "$tmp"

sudo ln -sf /opt/Postman/Postman /usr/local/bin/postman
sudo tee /usr/share/applications/postman.desktop > /dev/null <<'EOF'
[Desktop Entry]
Type=Application
Name=Postman
Comment=API Development Environment
Exec=/opt/Postman/Postman %U
Icon=/opt/Postman/app/resources/app/assets/icon.png
Terminal=false
Categories=Development;
EOF
ok "Postman installed"
