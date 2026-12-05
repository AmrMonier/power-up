#!/usr/bin/env bash
# Always installed: base tools the other installers rely on.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Essential packages"

PACKAGES=(git wget curl gpg ca-certificates lsb-release software-properties-common apt-transport-https jq unzip)

apt_update
for pkg in "${PACKAGES[@]}"; do
    if apt_install "$pkg"; then
        ok "$pkg"
    else
        fail "Failed to install $pkg"
    fi
done
