#!/usr/bin/env bash
# Laravel — pick PHP, Rust and/or Go. Each one installs only what it needs:
#   Laravel PHP   PHP + Composer + Laravel CLI (php.new), Node.js
#   Laravel Rust  Rust ≥ 1.99 (rustup), Node.js, Laravel CLI
#   Laravel Go    Go ≥ 1.27, Node.js, Laravel CLI
# Requirements come from the official install guides at laravel.com/docs,
# laravel.com/rust/docs and laravel.com/go/docs.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Laravel"
CLI_DIR="$HOME/.laravel/bin"               # Laravel CLI from laravel.com/install.sh
HERD_DIR="$HOME/.config/herd-lite/bin"     # PHP, Composer and CLI from php.new

RUST_MIN=1.99
GO_MIN=1.27

laravel_bin() {
    local d
    for d in "$CLI_DIR" "$HERD_DIR"; do
        [ -x "$d/laravel" ] && { echo "$d/laravel"; return 0; }
    done
    command -v laravel
}

is_installed()    { laravel_bin > /dev/null 2>&1; }
current_version() { "$(laravel_bin)" --version 2>/dev/null | head -1; }

ask_flavors() {
    {
        echo
        echo "Which Laravel do you want? (space-separated numbers)"
        echo "  1) Laravel PHP          PHP, Composer, Node.js"
        echo "  2) Laravel Rust (beta)  Rust ≥ $RUST_MIN, Node.js"
        echo "  3) Laravel Go (beta)    Go ≥ $GO_MIN, Node.js"
    } >&2
    local answer choice flavors=""
    read -r -p "Choose [1]: " answer
    answer=${answer:-1}
    for choice in ${answer//,/ }; do
        case "$choice" in
            1) flavors+=" php" ;;
            2) flavors+=" rust" ;;
            3) flavors+=" go" ;;
            *) warn "Ignoring unknown choice: $choice" >&2 ;;
        esac
    done
    echo "$flavors"
}

# Install a toolchain, or update it when the installed one is older than needed.
ensure_min_version() {
    local script="$SCRIPTS_DIR/$1" min=$2 label=$3 current
    if bash "$script" status; then
        current=$(bash "$script" version)
        if version_ge "$current" "$min"; then
            ok "$label $current already installed"
        else
            info "$label $current is older than $min, updating"
            bash "$script" update
        fi
    else
        bash "$script" install
    fi
}

install_php() {
    info "Installing PHP, Composer and the Laravel CLI (php.new)"
    /bin/bash -c "$(curl -fsSL https://php.new/install/linux)"
    # php.new only edits the rc file of the shell running right now.
    append_to_rc 'export PATH="$HOME/.config/herd-lite/bin:$PATH"'
    append_to_rc 'export PHP_INI_SCAN_DIR="$HOME/.config/herd-lite/bin:$PHP_INI_SCAN_DIR"'
    ok "PHP $("$HERD_DIR/php" -r 'echo PHP_VERSION;') and Composer installed"
}

install_cli() {
    info "Installing the Laravel CLI"
    curl -fsSL https://laravel.com/install.sh | LARAVEL_CLI_NO_MODIFY_PATH=1 sh
    append_to_rc 'export PATH="$HOME/.laravel/bin:$PATH"'
    ok "Laravel CLI installed"
}

do_install() {
    local flavors
    flavors=$(ask_flavors)
    [ -n "$flavors" ] || fail "Nothing selected"

    # Every flavor builds its frontend with Node.js.
    ensure_installed dev/nodejs.sh

    for flavor in $flavors; do
        case "$flavor" in
            php)  install_php ;;
            rust) ensure_min_version dev/rust.sh "$RUST_MIN" Rust ;;
            go)   ensure_min_version dev/go.sh "$GO_MIN" Go ;;
        esac
    done

    # php.new already ships the CLI; Rust/Go need it on its own. (A `laravel`
    # from the old Composer installer doesn't count: it can't create Rust/Go apps.)
    if [ ! -x "$CLI_DIR/laravel" ] && [ ! -x "$HERD_DIR/laravel" ]; then
        install_cli
    fi
    ok "Laravel ($flavors ) ready — create an app with: laravel new my-app"
}

do_update() {
    if [ -x "$HERD_DIR/php" ]; then
        install_php  # php.new replaces PHP, Composer and the CLI with the latest
    fi
    if [ -x "$CLI_DIR/laravel" ]; then
        install_cli  # the installer always fetches the latest CLI
    fi
    ok "Laravel CLI: $(current_version)"
}

# Removes Laravel's own files (CLI, and php.new's PHP/Composer). Rust, Go and
# Node.js stay: other projects may use them.
do_remove() {
    rm -rf "$HOME/.laravel" "$HOME/.config/herd-lite" "$HOME/.config/laravel-cli"
}

run_installer "$@"
