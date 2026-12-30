#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  lacquer)
    if [[ -d "$HOME/.config/omarchy/plugins/io.github.deunnis.lacquer" ]]; then
      echo "Lacquer is already installed."
    else
      omarchy plugin add https://github.com/Deunnis/omarchy-lacquer
    fi
    ;;
  voxtype) omarchy-install-dictation-voxtype ;;
  *) echo "Usage: $0 lacquer|voxtype" >&2; exit 2 ;;
esac
