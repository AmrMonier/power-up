#!/usr/bin/env bash
# Shell aliases, added to both ~/.bashrc and ~/.zshrc.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Shell aliases"

append_to_rc 'alias clr="clear"'
ok "Added alias: clr → clear"
