#!/bin/sh
# Determinate manages nix.conf. Preserve any existing local settings.
set -eu
config=/etc/nix/nix.custom.conf
# After the first macOS switch, nix-darwin owns this file.
if [ "$(readlink "$config")" = /etc/static/nix/nix.custom.conf ]; then
    exit 0
fi
test -f "$config" || { echo "Expected Determinate Nix at $config" >&2; exit 1; }
install -m 644 "$1" /etc/nix/nix-community.conf
if ! grep -Fxq 'include nix-community.conf' "$config"; then
    printf '\ninclude nix-community.conf\n' >> "$config"
fi
