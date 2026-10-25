#!/usr/bin/env bash
set -euo pipefail

if command -v nvim >/dev/null 2>&1; then
  echo "Neovim ist bereits installiert: $(command -v nvim)"
  exit 0
fi

if ! command -v apt-get >/dev/null 2>&1; then
  echo "apt-get wurde nicht gefunden. Dieses Script ist für Ubuntu." >&2
  exit 1
fi

sudo apt-get update
sudo apt-get install neovim
