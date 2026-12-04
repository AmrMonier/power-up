#!/usr/bin/env bash
# Shell aliases, added to both ~/.bashrc and ~/.zshrc. Safe to run again:
# lines that are already there are not added twice.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Shell aliases"

do_install() {
    append_to_rc 'alias clr="clear"'
    ok "Alias ready: clr → clear"
}

run_installer "$@"
