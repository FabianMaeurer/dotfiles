#!/usr/bin/env bash
set -euo pipefail

plugin="$HOME/.config/omarchy/plugins/io.github.l0adn9.omaface"
view="$plugin/LockView.qml"
source_view="$HOME/.config/omaface/LockView.qml"
if ! command -v omaface >/dev/null || [[ ! -f $plugin/manifest.json || ! -f $view || -L $view ]]; then
  echo "Install and set up omaFace first. Expected a regular $view" >&2
  exit 1
fi
omarchy plugin validate "$plugin"
[[ ${1:-} == --apply ]] || exit 0
[[ -f $source_view ]] || { echo "Stow omaface first." >&2; exit 1; }


# Only replace the original view this customization was based on or our last copy.
base=b0c8d55befa79a7dd19bc9640eb50583c7474cdcf29fd556c53b757dca4c2c0d
state="$HOME/.local/state/omaface-view"
current=$(sha256sum < "$view" | cut -d' ' -f1)
if cmp -s "$view" "$source_view"; then
  mkdir -p "$state"
  echo "$current" > "$state/last"
  exit 0
fi
if [[ $current != "$base" && $current != "$(cat "$state/last" 2>/dev/null || true)" ]]; then
  echo "Unknown omaFace layout. Compare $view with $source_view before updating." >&2
  exit 1
fi
mkdir -p "$state"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
candidate="$tmp/${plugin##*/}"
cp -a "$plugin" "$candidate"
cp "$source_view" "$candidate/LockView.qml"
omarchy plugin validate "$candidate"
backup=$(mktemp "$state/LockView.XXXXXXXX")
cp -p "$view" "$backup"
echo "Previous view saved at $backup"
pending=$(mktemp "$plugin/../.omaface-view.XXXXXXXX")
install -m 644 "$candidate/LockView.qml" "$pending"
cmp -s "$view" "$backup" || { echo "View changed during setup" >&2; exit 1; }
mv -f "$pending" "$view"
sha256sum < "$view" | cut -d' ' -f1 > "$state/last"
