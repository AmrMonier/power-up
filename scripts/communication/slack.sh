#!/usr/bin/env bash
# Slack — asks Slack's release API for the latest .deb and installs it.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Slack"
require_amd64 "Slack"

url=$(curl -fsSL "https://slack.com/api/desktop.latestRelease?arch=x64&variant=deb" | jq -r '.download_url // empty')
[ -n "$url" ] || fail "Could not find the latest Slack download"

install_deb_from_url "$url" slack
ok "Slack installed"
