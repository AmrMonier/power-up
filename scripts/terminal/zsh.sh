#!/usr/bin/env bash
# Zsh + Oh My Zsh, and make zsh the default shell.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Zsh + Oh My Zsh"

apt_install zsh
ok "Zsh installed"

if [ -d "$HOME/.oh-my-zsh" ]; then
    ok "Oh My Zsh already installed (it updates itself)"
else
    info "Installing Oh My Zsh"
    RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
    ok "Oh My Zsh installed"
fi

info "Setting zsh as the default shell for $USER"
sudo chsh -s "$(command -v zsh)" "$USER"
ok "Default shell set to zsh (takes effect on next login)"
