#!/usr/bin/env bash
# Rust (latest stable) via rustup, the official toolchain installer.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Rust"
RUSTUP="$HOME/.cargo/bin/rustup"

is_installed()    { [ -x "$RUSTUP" ]; }
current_version() { "$HOME/.cargo/bin/rustc" --version | cut -d' ' -f2; }

do_install() {
    info "Installing build tools (needed to compile and link Rust code)"
    apt_install build-essential pkg-config libssl-dev
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable
    append_to_rc '[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"'
    ok "Rust $(current_version) installed"
}

do_update() {
    "$RUSTUP" self update || true  # not allowed when rustup came from a distro package
    "$RUSTUP" update stable
    ok "Rust $(current_version) installed"
}

do_remove() { "$RUSTUP" self uninstall -y; }

run_installer "$@"
