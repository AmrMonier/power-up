#!/usr/bin/env bash
# VLC media player from the Ubuntu archive.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "VLC"

apt_install vlc
ok "VLC installed"
