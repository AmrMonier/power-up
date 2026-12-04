#!/usr/bin/env bash
# Brave Browser from Brave's official apt repository.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Brave Browser"

# Old-style source written by earlier versions of power-up.
sudo rm -f /etc/apt/sources.list.d/brave-browser-release.list

sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
    https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
sudo curl -fsSLo /etc/apt/sources.list.d/brave-browser-release.sources \
    https://brave-browser-apt-release.s3.brave.com/brave-browser.sources

apt_update
apt_install brave-browser
ok "Brave installed"
