#!/usr/bin/env bash
# Laravel: latest PHP, Composer and the Laravel installer, using php.new —
# the method in the official Laravel installation docs.
set -Eeo pipefail
source "$(dirname "$0")/../lib/common.sh"

title "Laravel (PHP + Composer + Laravel installer)"

/bin/bash -c "$(curl -fsSL https://php.new/install/linux)"

# php.new only edits the rc file of the shell you are running right now,
# so make sure both bash and zsh can find php/composer/laravel.
append_to_rc 'export PATH="$HOME/.config/herd-lite/bin:$PATH"'
append_to_rc 'export PHP_INI_SCAN_DIR="$HOME/.config/herd-lite/bin:$PHP_INI_SCAN_DIR"'
ok "PHP, Composer and Laravel installer ready"
