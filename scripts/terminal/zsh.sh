#!/usr/bin/env bash
# Zsh + Oh My Zsh, and make zsh the default shell.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="Zsh + Oh My Zsh"
OMZ="$HOME/.oh-my-zsh"

is_installed()    { pkg_installed zsh && [ -d "$OMZ" ]; }
current_version() { echo "zsh $(pkg_version zsh)"; }

do_update() {
    apt_upgrade zsh
    if [ -d "$OMZ" ]; then
        info "Updating Oh My Zsh"
        ZSH="$OMZ" zsh -f "$OMZ/tools/upgrade.sh"
    fi
    ok "$NAME updated"
}

# Zsh itself stays installed (it may be your login shell); only Oh My Zsh is
# moved aside so it can be installed fresh.
do_remove() {
    if [ -d "$OMZ" ]; then
        local backup
        backup="$OMZ.bak-$(date +%Y%m%d%H%M%S)"
        mv "$OMZ" "$backup"
        ok "Moved old Oh My Zsh to $backup"
    fi
}

do_install() {
    apt_install zsh
    ok "Zsh installed"

    if [ -d "$OMZ" ]; then
        ok "Oh My Zsh already present"
    else
        info "Installing Oh My Zsh"
        local old_rc="" keep=no
        [ -f "$HOME/.zshrc" ] && old_rc=$(cat "$HOME/.zshrc")
        # A ~/.zshrc that already loads Oh My Zsh (a reinstall) is kept as is.
        grep -q 'oh-my-zsh.sh' <<< "$old_rc" && keep=yes
        KEEP_ZSHRC=$keep RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
        # Otherwise the installer swaps ~/.zshrc for its template, so carry over
        # what was there before (PATH, NVM, aliases…).
        if [ -n "$old_rc" ] && [ "$keep" = no ]; then
            printf '\n# ── Restored from your previous ~/.zshrc ──\n%s\n' "$old_rc" >> "$HOME/.zshrc"
            ok "Kept the lines from your previous ~/.zshrc"
        fi
        ok "Oh My Zsh installed"
    fi

    info "Setting zsh as the default shell for $USER"
    sudo chsh -s "$(command -v zsh)" "$USER"
    ok "Default shell set to zsh (takes effect on next login)"
}

run_installer "$@"
