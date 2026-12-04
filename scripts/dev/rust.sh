#!/usr/bin/env bash
# Rust (latest stable) via rustup, the official toolchain installer.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Rust"

info "Installing build tools (needed to compile and link Rust code)"
apt_install build-essential pkg-config libssl-dev

if command -v rustup > /dev/null 2>&1 || [ -x "$HOME/.cargo/bin/rustup" ]; then
    info "rustup already installed, updating to the latest stable toolchain"
    "$HOME/.cargo/bin/rustup" update stable
else
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable
fi

append_to_rc '. "$HOME/.cargo/env"'
ok "Rust $("$HOME/.cargo/bin/rustc" --version | cut -d' ' -f2) installed"
