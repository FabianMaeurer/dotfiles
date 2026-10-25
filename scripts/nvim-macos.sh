#!/usr/bin/env bash
set -euo pipefail

if command -v nvim >/dev/null 2>&1; then
  echo "Neovim ist bereits installiert: $(command -v nvim)"
  exit 0
fi

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew ist nicht installiert. Bitte installiere Homebrew und starte das Script erneut." >&2
  exit 1
fi

brew install neovim
