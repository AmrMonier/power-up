#!/usr/bin/env bash
# Claude Code via Anthropic's official native installer (always the latest
# release; it keeps itself up to date afterwards).
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Claude Code"

curl -fsSL https://claude.ai/install.sh | bash
append_to_rc 'export PATH="$HOME/.local/bin:$PATH"'
ok "Claude Code installed — run 'claude' in a new terminal to sign in"
