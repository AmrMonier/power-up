#!/usr/bin/env bash
# Node.js via the latest NVM release, plus the package managers you choose.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Node.js (NVM)"

# ── Latest NVM release ────────────────────────────────────────────────────────
latest_nvm_version() {
    local v
    # GitHub redirects /releases/latest to /releases/tag/<version>.
    v=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/nvm-sh/nvm/releases/latest 2>/dev/null | sed -n 's#.*/tag/##p')
    if [ -z "$v" ]; then
        # Fall back to the version the README's install command points at.
        v=$(curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/master/README.md | grep -oE 'nvm-sh/nvm/v[0-9]+\.[0-9]+\.[0-9]+/install\.sh' | head -1 | grep -oE 'v[0-9]+\.[0-9]+\.[0-9]+')
    fi
    [ -n "$v" ] || fail "Could not determine the latest NVM version"
    echo "$v"
}

NVM_VERSION=$(latest_nvm_version)
info "Installing NVM $NVM_VERSION"
# PROFILE=/dev/null: we add the loader to both bashrc and zshrc ourselves below.
curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh" | PROFILE=/dev/null bash
ok "NVM $NVM_VERSION installed"

append_to_rc 'export NVM_DIR="$HOME/.nvm"'
append_to_rc '[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"'
append_to_rc '[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"'

# nvm is not compatible with `set -e`, so check errors explicitly from here on.
set +e
export NVM_DIR="$HOME/.nvm"
# shellcheck disable=SC1091
. "$NVM_DIR/nvm.sh" || fail "Could not load NVM"

# ── Node version ──────────────────────────────────────────────────────────────
echo
echo "Which Node.js version?"
echo "  1) Latest LTS      (recommended)"
echo "  2) Latest Current  (newest features)"
read -r -p "Choose [1]: " node_choice
case "${node_choice:-1}" in
    2) NODE_TARGET=node ;;
    *) NODE_TARGET=--lts ;;
esac

nvm install "$NODE_TARGET" || fail "Failed to install Node.js"
nvm alias default "$(nvm current)" > /dev/null
ok "Node.js $(node -v) installed (npm $(npm -v))"

# ── Package managers ──────────────────────────────────────────────────────────
echo
echo "npm is installed with Node. Pick any extra package managers"
echo "(space-separated numbers, Enter for none):"
echo "  1) Yarn"
echo "  2) pnpm"
echo "  3) Bun"
read -r -p "Package managers: " pm_choice

for choice in ${pm_choice//,/ }; do
    case "$choice" in
        1)
            info "Installing Yarn"
            npm install --global yarn@latest || fail "Failed to install Yarn"
            ok "Yarn $(yarn -v) installed"
            ;;
        2)
            info "Installing pnpm"
            npm install --global pnpm@latest || fail "Failed to install pnpm"
            ok "pnpm $(pnpm -v) installed"
            ;;
        3)
            info "Installing Bun"
            curl -fsSL https://bun.sh/install | bash || fail "Failed to install Bun"
            append_to_rc 'export BUN_INSTALL="$HOME/.bun"'
            append_to_rc 'export PATH="$BUN_INSTALL/bin:$PATH"'
            ok "Bun $("$HOME/.bun/bin/bun" --version) installed"
            ;;
        *) warn "Ignoring unknown choice: $choice" ;;
    esac
done

# ── Global dev tools ──────────────────────────────────────────────────────────
info "Installing global npm tools (nodemon, typescript)"
npm install --global nodemon@latest typescript@latest || fail "Failed to install nodemon/typescript"
ok "nodemon and typescript installed"
