#!/usr/bin/env bash
# Mailspring — latest .deb from Mailspring's update server.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Mailspring"
require_amd64 "Mailspring"

install_deb_from_url "https://updates.getmailspring.com/download?platform=linuxDeb" mailspring
ok "Mailspring installed"
