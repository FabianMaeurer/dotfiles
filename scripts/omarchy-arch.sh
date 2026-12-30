#!/usr/bin/env bash
set -euo pipefail

sudo pacman -S --needed python-numpy libpulse ffmpegthumbnailer socat

# The bar configuration already includes the Wireless Display widget.
yay -S --needed doubletake-alchemy-bin
if [[ ! -f "$HOME/.config/omarchy/plugins/omarchy-wireless-display/manifest.json" ]]; then
  omarchy plugin add https://github.com/alchemy/omarchy-wireless-display.git --enable
fi
