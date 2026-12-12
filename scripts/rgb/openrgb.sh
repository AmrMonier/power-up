#!/usr/bin/env bash
# OpenRGB — open-source RGB lighting control for most brands. Installs the
# latest release's AppImage (the .deb builds target Debian, not Ubuntu) to
# /opt/openrgb, with the udev rules and i2c module OpenRGB's docs require.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

NAME="OpenRGB"
DIR=/opt/openrgb
APPIMAGE="$DIR/OpenRGB.AppImage"
RULES=/etc/udev/rules.d/60-openrgb.rules

is_installed()    { [ -x "$APPIMAGE" ]; }
current_version() { cat "$DIR/VERSION" 2>/dev/null; }

latest_release() { curl -fsSL https://codeberg.org/api/v1/repos/OpenRGB/OpenRGB/releases/latest; }

do_install() {
    local arch release tag url tmp
    case "$(dpkg --print-architecture)" in
        amd64) arch=x86_64 ;;
        arm64) arch=arm64 ;;
        *) fail "Unsupported architecture for $NAME" ;;
    esac
    release=$(latest_release) || fail "Could not reach OpenRGB's release server"
    tag=$(jq -r '.tag_name' <<< "$release")
    url=$(jq -r --arg a "_${arch}_" '.assets[].browser_download_url | select(endswith(".AppImage") and contains($a))' <<< "$release" | head -1)
    [ -n "$url" ] || fail "Could not find the OpenRGB AppImage for $arch"

    info "Installing AppImage support (FUSE 2)"
    apt_install libfuse2t64 2>/dev/null || apt_install libfuse2

    tmp=$(mktemp -d)
    info "Downloading OpenRGB ${tag#release_}"
    curl -fsSL -o "$tmp/OpenRGB.AppImage" "$url"
    sudo install -d "$DIR"
    sudo install -m 0755 "$tmp/OpenRGB.AppImage" "$APPIMAGE"
    echo "${tag#release_}" | sudo tee "$DIR/VERSION" > /dev/null
    rm -rf "$tmp"
    sudo ln -sf "$APPIMAGE" /usr/local/bin/openrgb

    sudo tee /usr/share/applications/openrgb.desktop > /dev/null <<DESKTOP
[Desktop Entry]
Type=Application
Name=OpenRGB
Comment=Control RGB lighting
Exec=$APPIMAGE
Icon=preferences-desktop-color
Terminal=false
Categories=Utility;Settings;
DESKTOP

    info "Installing udev rules so OpenRGB can reach your devices without root"
    sudo mkdir -p /etc/udev/rules.d
    sudo "$APPIMAGE" --generate-udev-rules "$RULES"
    sudo udevadm control --reload-rules
    sudo udevadm trigger

    info "Loading the i2c-dev module (needed for RAM and motherboard lighting)"
    echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf > /dev/null
    sudo modprobe i2c-dev || warn "Couldn't load i2c-dev now; it will load on next boot"

    ok "$NAME ${tag#release_} installed"
}

do_update() {
    local latest
    latest=$(latest_release | jq -r '.tag_name')
    if [ "${latest#release_}" = "$(current_version)" ]; then
        ok "$NAME is already the latest version ($(current_version))"
    else
        do_install
    fi
}

do_remove() {
    sudo rm -rf "$DIR" /usr/local/bin/openrgb /usr/share/applications/openrgb.desktop "$RULES"
    sudo udevadm control --reload-rules
}

run_installer "$@"
