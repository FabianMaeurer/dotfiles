#!/usr/bin/env bash
set -euo pipefail

if command -v starship >/dev/null 2>&1; then
  echo "Starship ist bereits installiert: $(command -v starship)"
  exit 0
fi

if ! command -v pacman >/dev/null 2>&1; then
  echo "pacman wurde nicht gefunden. Dieses Script ist für Arch Linux." >&2
  exit 1
fi

sudo pacman -S --needed starship
