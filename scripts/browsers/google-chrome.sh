#!/usr/bin/env bash
# Google Chrome (stable). The .deb also registers Google's apt repo, so
# future updates come through apt.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Google Chrome"
require_amd64 "Google Chrome"

install_deb_from_url "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" google-chrome
ok "Google Chrome installed"
