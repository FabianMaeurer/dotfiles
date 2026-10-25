#!/usr/bin/env bash
set -euo pipefail

if command -v starship >/dev/null 2>&1; then
  echo "Starship ist bereits installiert: $(command -v starship)"
  exit 0
fi

if ! command -v apt-get >/dev/null 2>&1; then
  echo "apt-get wurde nicht gefunden. Dieses Script ist für Ubuntu." >&2
  exit 1
fi

sudo apt-get update

# Starship liegt ab Ubuntu 25.04 in den Ubuntu-Paketquellen. Auf älteren
# Versionen verwenden wir den offiziellen Installer.
if apt-cache show starship >/dev/null 2>&1; then
  sudo apt-get install starship
else
  if ! command -v curl >/dev/null 2>&1; then
    echo "curl wird für den offiziellen Starship-Installer benötigt." >&2
    exit 1
  fi
  installer=$(mktemp)
  trap 'rm -f "$installer"' EXIT
  curl -fsSL https://starship.rs/install.sh -o "$installer"
  sh "$installer" -y
fi
