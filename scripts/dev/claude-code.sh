#!/usr/bin/env bash
# Claude Code via Anthropic's official native installer (always the latest
# release; it keeps itself up to date afterwards).
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Claude Code"
BIN="$HOME/.local/bin/claude"

is_installed()    { [ -x "$BIN" ] || command -v claude > /dev/null 2>&1; }
current_version() { "$(command -v claude || echo "$BIN")" --version 2>/dev/null; }
do_update()       { "$(command -v claude || echo "$BIN")" update && ok "$NAME updated"; }
# Removes the program only; your settings in ~/.claude are kept.
do_remove()       { rm -f "$BIN"; rm -rf "$HOME/.local/share/claude"; }

do_install() {
    curl -fsSL https://claude.ai/install.sh | bash
    append_to_rc 'export PATH="$HOME/.local/bin:$PATH"'
    ok "$NAME installed — run 'claude' in a new terminal to sign in"
}

run_installer "$@"
