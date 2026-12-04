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
# Zsh before anything that writes to ~/.zshrc, and Aliases last.
SOFTWARE=(
    "Browsers|Google Chrome|browsers/google-chrome.sh|Official .deb, updates via Google's apt repo"
    "Browsers|Brave|browsers/brave.sh|Official Brave apt repo"
    "Terminal & Shell|Ghostty|terminal/ghostty.sh|Latest community .deb (Ubuntu 24.04+)"
    "Terminal & Shell|Zsh + Oh My Zsh|terminal/zsh.sh|Sets zsh as your default shell"
    "Development|Node.js (NVM)|dev/nodejs.sh|Latest NVM; choose LTS/Current and Yarn/pnpm/Bun"
    "Development|Claude Code|dev/claude-code.sh|Anthropic's official native installer"
    "Development|Rust|dev/rust.sh|Latest stable toolchain via rustup"
    "Development|Laravel|dev/laravel.sh|Latest PHP + Composer + Laravel installer (php.new)"
    "Development|Docker Engine|dev/docker-engine.sh|Engine, Buildx and Compose from Docker's apt repo"
    "Development|Docker Desktop|dev/docker-desktop.sh|Latest release from docker.com"
    "Development|Postman|dev/postman.sh|Latest release, installed to /opt/Postman"
    "Database|DBeaver CE|database/dbeaver.sh|Official DBeaver apt repo"
    "Editors|VS Code|editors/vscode.sh|Latest stable .deb, updates via Microsoft's apt repo"
    "Editors|Sublime Text|editors/sublime-text.sh|Official Sublime HQ apt repo (stable)"
    "Communication|Slack|communication/slack.sh|Latest .deb from Slack"
    "Communication|Mailspring|communication/mailspring.sh|Latest .deb from Mailspring"
    "Media|VLC|media/vlc.sh|Ubuntu archive"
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

choose_software() {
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

[ "${#SELECTED[@]}" -gt 0 ] 2>/dev/null || choose_software

info "Some steps need administrator rights"
sudo -v || fail "sudo is required"
# Keep the sudo timestamp fresh until we're done.
while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &
SUDO_KEEPALIVE=$!
trap 'kill "$SUDO_KEEPALIVE" 2>/dev/null || true' EXIT

bash "$ROOT_DIR/scripts/core/essential-packages.sh" || fail "Essential packages failed; stopping."

SUCCEEDED=() FAILED=()
for i in "${SELECTED[@]}"; do
    name=$(field "${SOFTWARE[$i]}" 1)
    if bash "$ROOT_DIR/scripts/$(field "${SOFTWARE[$i]}" 2)"; then
        SUCCEEDED+=("$name")
    else
        FAILED+=("$name")
    fi
done

title "Summary"
for name in "${SUCCEEDED[@]}"; do ok "$name"; done
for name in "${FAILED[@]}"; do echo -e "${red}✘${clear} $name"; done
echo
echo "Open a new terminal (or log out and back in) so PATH, shell and group changes take effect."
[ "${#FAILED[@]}" -eq 0 ]
