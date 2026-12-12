#!/usr/bin/env bash
# Node.js via the latest NVM release, plus the package managers you choose.
# nvm is not compatible with `set -e`, so errors are checked explicitly.
set -Eo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Node.js (NVM)"
export NVM_DIR="$HOME/.nvm"

is_installed() { [ -s "$NVM_DIR/nvm.sh" ]; }

current_version() {
    load_nvm > /dev/null 2>&1 || return 1
    echo "nvm $(nvm --version), node $(nvm current)"
}

load_nvm() {
    # shellcheck disable=SC1091
    . "$NVM_DIR/nvm.sh" || fail "Could not load NVM"
}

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

# Installs NVM, or upgrades it in place when it is already there.
install_nvm() {
    local version
    version=$(latest_nvm_version) || exit 1
    info "Installing NVM $version"
    # PROFILE=/dev/null: we add the loader to both bashrc and zshrc ourselves.
    curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${version}/install.sh" | PROFILE=/dev/null bash \
        || fail "Failed to install NVM"
    append_to_rc 'export NVM_DIR="$HOME/.nvm"'
    append_to_rc '[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"'
    append_to_rc '[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"'
    load_nvm
    ok "NVM $version ready"
}

ask_node_channel() {
    echo >&2
    echo "Which Node.js version?" >&2
    echo "  1) Latest LTS      (recommended)" >&2
    echo "  2) Latest Current  (newest features)" >&2
    read -r -p "Choose [1]: " choice
    if [ "$choice" = 2 ]; then echo node; else echo --lts; fi
}

install_package_managers() {
    echo
    echo "npm comes with Node. Pick any extra package managers"
    echo "(space-separated numbers, Enter for none):"
    echo "  1) Yarn"
    echo "  2) pnpm"
    echo "  3) Bun"
    read -r -p "Package managers: " pm_choice
    for choice in ${pm_choice//,/ }; do
        case "$choice" in
            1)
                npm install --global yarn@latest || fail "Failed to install Yarn"
                ok "Yarn $(yarn -v) installed" ;;
            2)
                npm install --global pnpm@latest || fail "Failed to install pnpm"
                ok "pnpm $(pnpm -v) installed" ;;
            3)
                curl -fsSL https://bun.sh/install | bash || fail "Failed to install Bun"
                append_to_rc 'export BUN_INSTALL="$HOME/.bun"'
                append_to_rc 'export PATH="$BUN_INSTALL/bin:$PATH"'
                ok "Bun $("$HOME/.bun/bin/bun" --version) installed" ;;
            *) warn "Ignoring unknown choice: $choice" ;;
        esac
    done
}

do_install() {
    install_nvm
    local target
    target=$(ask_node_channel)
    nvm install "$target" || fail "Failed to install Node.js"
    nvm alias default "$(nvm current)" > /dev/null
    ok "Node.js $(node -v) installed (npm $(npm -v))"

    install_package_managers

    info "Installing global npm tools (nodemon, typescript)"
    npm install --global nodemon@latest typescript@latest || fail "Failed to install nodemon/typescript"
    ok "nodemon and typescript installed"
}

do_update() {
    install_nvm  # re-running the installer upgrades NVM
    local target previous
    target=$(ask_node_channel)
    previous=$(nvm current)
    # Bring global packages (yarn, pnpm, nodemon, …) along to the new Node.
    nvm install "$target" --reinstall-packages-from="$previous" --latest-npm || fail "Failed to update Node.js"
    nvm alias default "$(nvm current)" > /dev/null
    ok "Node.js $(node -v) is now the default (was $previous)"
    if [ -x "$HOME/.bun/bin/bun" ]; then
        "$HOME/.bun/bin/bun" upgrade && ok "Bun updated"
    fi
}

do_remove() { rm -rf "$NVM_DIR"; }

run_installer "$@"
