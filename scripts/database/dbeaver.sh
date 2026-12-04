#!/usr/bin/env bash
# DBeaver Community Edition from DBeaver's official apt repository.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "DBeaver CE"

curl -fsSL https://dbeaver.io/debs/dbeaver.gpg.key | sudo gpg --dearmor --yes -o /usr/share/keyrings/dbeaver.gpg.key
echo "deb [signed-by=/usr/share/keyrings/dbeaver.gpg.key] https://dbeaver.io/debs/dbeaver-ce /" \
    | sudo tee /etc/apt/sources.list.d/dbeaver.list > /dev/null

apt_update
apt_install dbeaver-ce
ok "DBeaver CE installed"
