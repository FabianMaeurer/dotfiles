#!/usr/bin/env bash
set -euo pipefail

if command -v starship >/dev/null 2>&1; then
  echo "Starship ist bereits installiert: $(command -v starship)"
  exit 0
fi

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew ist nicht installiert. Bitte installiere Homebrew und starte das Script erneut." >&2
  exit 1
fi

brew install starship
