#!/usr/bin/env bash
# power-up: pick the software you want, then install it all in one go.
#
#   ./power-up.sh          interactive menu
#   ./power-up.sh --list   print the available software and exit
#   ./power-up.sh --all    install everything without asking
set -Eeo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$ROOT_DIR/scripts/lib/common.sh"

# ── Software registry ─────────────────────────────────────────────────────────
# "Category|Name|Script|Description" — items install in this order, so keep
# Zsh before anything that writes to ~/.zshrc, Rust/Go before Laravel, and
# Aliases last.
SOFTWARE=(
    "Browsers|Google Chrome|browsers/google-chrome.sh|Official .deb, updates via Google's apt repo"
    "Browsers|Brave|browsers/brave.sh|Official Brave apt repo"
    "Terminal & Shell|Ghostty|terminal/ghostty.sh|Latest community .deb (Ubuntu 24.04+)"
    "Terminal & Shell|Zsh + Oh My Zsh|terminal/zsh.sh|Sets zsh as your default shell"
    "Development|Node.js (NVM)|dev/nodejs.sh|Latest NVM; choose LTS/Current and Yarn/pnpm/Bun"
    "Development|Claude Code|dev/claude-code.sh|Anthropic's official native installer"
    "Development|Rust|dev/rust.sh|Latest stable toolchain via rustup"
    "Development|Go|dev/go.sh|Latest release from go.dev"
    "Development|Laravel|dev/laravel.sh|Choose PHP, Rust and/or Go — each with only its dependencies"
    "Development|Docker Engine|dev/docker-engine.sh|Native engine, Buildx and Compose from Docker's apt repo"
    "Development|Docker Desktop|dev/docker-desktop.sh|Latest GUI app from docker.com (runs its own engine in a VM)"
    "Development|Postman|dev/postman.sh|Latest release, installed to /opt/Postman"
    "Database|DBeaver CE|database/dbeaver.sh|Official DBeaver apt repo"
    "Editors|VS Code|editors/vscode.sh|Latest stable .deb, updates via Microsoft's apt repo"
    "Editors|VSCodium|editors/vscodium.sh|Open-source VS Code build, official VSCodium apt repo"
    "Editors|Sublime Text|editors/sublime-text.sh|Official Sublime HQ apt repo (stable)"
    "Productivity|Obsidian|productivity/obsidian.sh|Latest .deb from the official GitHub releases"
    "Communication|Slack|communication/slack.sh|Latest .deb from Slack"
    "Communication|Discord|communication/discord.sh|Latest .deb from Discord"
    "Communication|Mailspring|communication/mailspring.sh|Latest .deb from Mailspring"
    "Gaming|Steam|gaming/steam.sh|Valve's official .deb + 32-bit libraries"
    "Media|VLC|media/vlc.sh|Ubuntu archive"
    "RGB Lighting|OpenRGB|rgb/openrgb.sh|Open source, most brands; latest AppImage + udev rules"
    "RGB Lighting|SignalRGB|rgb/signalrgb.sh|Linux beta; official apt repo"
    "Config|Shell aliases|config/aliases.sh|clr → clear"
)

field() { local IFS='|'; read -r -a parts <<< "$1"; echo "${parts[$2]}"; }

render_list() {
    local i last_cat="" cat
    echo -e "\n${bold}Available software${clear}  (essential packages are always installed)"
    for i in "${!SOFTWARE[@]}"; do
        cat=$(field "${SOFTWARE[$i]}" 0)
        if [ "$cat" != "$last_cat" ]; then
            echo -e "\n  ${magenta}${cat}${clear}"
            last_cat=$cat
        fi
        printf "   ${cyan}%2d)${clear} %-18s %s\n" "$((i + 1))" "$(field "${SOFTWARE[$i]}" 1)" "$(field "${SOFTWARE[$i]}" 3)"
    done
    echo
}

# Parse "1 3 5-8", "1,2,3" or "a"/"all" into the global SELECTED array (0-based).
parse_selection() {
    local input=$1 token start end n count=${#SOFTWARE[@]}
    local -A seen=()
    SELECTED=()
    if [[ "$input" =~ ^[[:space:]]*(a|all)[[:space:]]*$ ]]; then
        for ((n = 0; n < count; n++)); do SELECTED+=("$n"); done
        return 0
    fi
    for token in ${input//,/ }; do
        if [[ "$token" =~ ^([0-9]+)-([0-9]+)$ ]]; then
            start=${BASH_REMATCH[1]} end=${BASH_REMATCH[2]}
        elif [[ "$token" =~ ^[0-9]+$ ]]; then
            start=$token end=$token
        else
            warn "Not a number or range: '$token'"; return 1
        fi
        if ((start < 1 || end > count || start > end)); then
            warn "Out of range: '$token' (choose 1-$count)"; return 1
        fi
        for ((n = start; n <= end; n++)); do seen[$((n - 1))]=1; done
    done
    ((${#seen[@]} > 0)) || { warn "Nothing selected"; return 1; }
    # Keep registry order regardless of how the numbers were typed.
    for ((n = 0; n < count; n++)); do [ -n "${seen[$n]:-}" ] && SELECTED+=("$n"); done
    return 0
}

# Typed fallback, used when there is no interactive terminal.
choose_software_typed() {
    local input answer i
    while true; do
        render_list
        echo -e "Enter the numbers to install, e.g. ${bold}1 3 5-8${clear}, ${bold}a${clear} for all, ${bold}q${clear} to quit."
        read -r -p "> " input
        [[ "$input" =~ ^[[:space:]]*q[[:space:]]*$ ]] && { echo "Bye."; exit 0; }
        parse_selection "$input" || continue

        echo -e "\n${bold}You selected:${clear}"
        for i in "${SELECTED[@]}"; do echo "  • $(field "${SOFTWARE[$i]}" 1)"; done
        read -r -p "Install these? [Y/n/e(dit)] " answer
        case "${answer:-Y}" in
            [Yy]*) return 0 ;;
            [Nn]*) echo "Bye."; exit 0 ;;
            *) continue ;;
        esac
    done
}

# Remember which items are installed so the menu can mark them and
# check_existing doesn't have to look again.
declare -A INSTALLED=()
detect_installed() {
    local i
    info "Checking what is already installed"
    for i in "${!SOFTWARE[@]}"; do
        if bash "$ROOT_DIR/scripts/$(field "${SOFTWARE[$i]}" 2)" status > /dev/null 2>&1; then
            INSTALLED[$i]=1
        else
            INSTALLED[$i]=0
        fi
    done
}

# Arrow-key checklist: ↑/↓ move, space ticks, enter confirms.
choose_software_interactive() {
    local i picked choice
    detect_installed
    SELECTED=()
    while true; do
        MENU_TITLE="Power-up: pick the software to install  (essential packages are always installed)"
        MENU_MODE=multi MENU_CURSOR=0 MENU_MIN=1
        MENU_LABELS=() MENU_DESCS=() MENU_GROUPS=() MENU_TAGS=() MENU_CHECKED=()
        for i in "${!SOFTWARE[@]}"; do
            MENU_GROUPS+=("$(field "${SOFTWARE[$i]}" 0)")
            MENU_LABELS+=("$(field "${SOFTWARE[$i]}" 1)")
            MENU_DESCS+=("$(field "${SOFTWARE[$i]}" 3)")
            if ((INSTALLED[$i])); then MENU_TAGS+=("installed"); else MENU_TAGS+=(""); fi
            if is_selected "$i"; then MENU_CHECKED+=(1); else MENU_CHECKED+=(0); fi
        done
        picked=$(menu_run) || { echo "Bye."; exit 0; }
        read -r -a SELECTED <<< "$picked"

        echo -e "\n${bold}You selected:${clear}"
        for i in "${SELECTED[@]}"; do echo "  • $(field "${SOFTWARE[$i]}" 1)"; done
        choice=$(choose_one "Install these ${#SELECTED[@]} item(s)?" 0 \
            "Yes, continue" "No, go back and change the selection" "Quit") || { echo "Bye."; exit 0; }
        case "$choice" in
            0) return 0 ;;
            1) continue ;;
            *) echo "Bye."; exit 0 ;;
        esac
    done
}

choose_software() {
    if menu_is_interactive; then
        choose_software_interactive
    else
        choose_software_typed
    fi
}

# ── Main ──────────────────────────────────────────────────────────────────────
case "${1:-}" in
    --list) render_list; exit 0 ;;
    --all)  parse_selection all ;;
    "")     ;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) fail "Unknown option: $1 (try --help)" ;;
esac

if [ "$EUID" -eq 0 ]; then
    fail "Run power-up as your normal user (not with sudo). It asks for your password when needed."
fi
command -v apt-get > /dev/null || fail "power-up needs a Debian/Ubuntu based system (apt)."

index_of() {
    local i
    for i in "${!SOFTWARE[@]}"; do
        [ "$(field "${SOFTWARE[$i]}" 1)" = "$1" ] && { echo "$i"; return 0; }
    done
    return 1
}

is_selected() { local i; for i in "${SELECTED[@]}"; do [ "$i" = "$1" ] && return 0; done; return 1; }

drop_selected() {
    local i kept=()
    for i in "${SELECTED[@]}"; do [ "$i" = "$1" ] || kept+=("$i"); done
    SELECTED=("${kept[@]}")
}

# When two alternatives are both selected, explain and ask which to keep.
# Usage: pick_between "Name A" "Name B" "explanation…" "label A" "label B" "label both"
pick_between() {
    local a b choice
    a=$(index_of "$1") b=$(index_of "$2")
    is_selected "$a" && is_selected "$b" || return 0

    choice=$(choose_one "You picked both $1 and $2."$'\n'"$3"$'\n' 0 "$4" "$5" "$6") || choice=0
    case "$choice" in
        1) drop_selected "$a" ;;
        2) ;;
        *) drop_selected "$b" ;;
    esac
}

resolve_alternatives() {
    # No package conflict, but two separate daemons with separate images and containers.
    pick_between "Docker Engine" "Docker Desktop" \
"They don't conflict as packages, but they run two separate Docker daemons:
images, containers and volumes are not shared, and the docker command talks
to one at a time (docker context use default | desktop-linux)." \
        "Docker Engine only   native and lightweight (recommended for most dev work)" \
        "Docker Desktop only  GUI app; its engine runs in a VM" \
        "Both"

    # Both talk to the same hardware; running them together makes them fight
    # over your devices.
    pick_between "OpenRGB" "SignalRGB" \
"Both control the same RGB hardware, so only one should run at a time.
OpenRGB is open source and stable; SignalRGB for Linux is a beta with
more effects. Check your devices on each one's supported-devices list." \
        "OpenRGB only    (recommended)" \
        "SignalRGB only  (beta)" \
        "Both            (never run them at the same time)"
}

# For each selected item that is already installed, ask what to do with it.
# Fills ACTIONS[i] with install | update | reinstall | skip.
check_existing() {
    local i script name version can_update
    declare -gA ACTIONS=()
    for i in "${SELECTED[@]}"; do
        script="$ROOT_DIR/scripts/$(field "${SOFTWARE[$i]}" 2)"
        name=$(field "${SOFTWARE[$i]}" 1)
        if [ "${INSTALLED[$i]:-}" = 1 ] || { [ -z "${INSTALLED[$i]:-}" ] && bash "$script" status > /dev/null 2>&1; }; then
            version=$(bash "$script" version 2>/dev/null || true)
            can_update=""
            bash "$script" can-update && can_update=yes
            ACTIONS[$i]=$(ask_existing_action "$name" "$version" "$can_update")
        else
            ACTIONS[$i]=install
        fi
    done
}

[ "${#SELECTED[@]}" -gt 0 ] 2>/dev/null || choose_software
resolve_alternatives
check_existing

info "Some steps need administrator rights"
sudo -v || fail "sudo is required"
# Keep the sudo timestamp fresh until we're done.
while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &
SUDO_KEEPALIVE=$!
trap 'kill "$SUDO_KEEPALIVE" 2>/dev/null || true' EXIT

bash "$ROOT_DIR/scripts/core/essential-packages.sh" || fail "Essential packages failed; stopping."

SUCCEEDED=() FAILED=() SKIPPED=()
for i in "${SELECTED[@]}"; do
    name=$(field "${SOFTWARE[$i]}" 1)
    action=${ACTIONS[$i]}
    if [ "$action" = skip ]; then
        SKIPPED+=("$name")
        continue
    fi
    if bash "$ROOT_DIR/scripts/$(field "${SOFTWARE[$i]}" 2)" "$action"; then
        SUCCEEDED+=("$name ($action)")
    else
        FAILED+=("$name ($action)")
    fi
done

title "Summary"
for name in "${SUCCEEDED[@]}"; do ok "$name"; done
for name in "${SKIPPED[@]}"; do echo -e "${blue}–${clear} $name (skipped)"; done
for name in "${FAILED[@]}"; do echo -e "${red}✘${clear} $name"; done
echo
echo "Open a new terminal (or log out and back in) so PATH, shell and group changes take effect."
[ "${#FAILED[@]}" -eq 0 ]
