#!/usr/bin/env bash
# Visual Studio Code (latest stable .deb). The package also adds Microsoft's
# apt repo so updates come through apt.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Visual Studio Code"

# Answer the "add Microsoft repository?" prompt in advance.
echo "code code/add-microsoft-repo boolean true" | sudo debconf-set-selections

case "$(dpkg --print-architecture)" in
    amd64) os=linux-deb-x64 ;;
    arm64) os=linux-deb-arm64 ;;
    *) fail "Unsupported architecture for VS Code" ;;
esac

install_deb_from_url "https://code.visualstudio.com/sha/download?build=stable&os=$os" vscode
ok "VS Code installed"
