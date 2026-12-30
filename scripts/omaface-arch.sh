#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
id=io.github.l0adn9.omaface
plugin="$HOME/.config/omarchy/plugins/$id"
view="$plugin/LockView.qml"
source_view="$HOME/.config/omaface/LockView.qml"

fail() { echo "$*" >&2; exit 1; }
apply_view() (
  [[ -f $plugin/manifest.json && -f $view && ! -L $view ]] || fail "Missing regular omaFace view: $view"
  omarchy plugin validate "$plugin"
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
)

enabled() {
  jq -e --arg name "$1" 'any(.[]; .id == $name and .enabled)' <<<"$2" >/dev/null
}

verify() {
  local registry other
  registry=$(omarchy plugin list --json) || return 1
  enabled "$id" "$registry" || return 1
  for other in fabi.lock omarchy.lock omarchy.polkit; do
    if enabled "$other" "$registry"; then return 1; fi
  done
  omarchy-shell omaface status | jq -e --arg id "$id"     '.plugin == $id and .lock and .polkitRegistered and .face' >/dev/null || return 1
  omarchy-shell lock status | jq -e '.passwordPam and .face' >/dev/null || return 1
  omaface status --json | jq -e '.service and (.places | .lock and .sudo and .polkit and (.login | not))' >/dev/null || return 1
  omaface ready lock && cmp -s "$view" "$source_view"
}

fallback() {
  trap - EXIT INT TERM
  set +e
  echo "Setup failed. Requesting the stock lock screen and polkit agent." >&2
  omarchy plugin disable "$id"
  omarchy plugin disable fabi.lock 2>/dev/null
  omarchy plugin enable omarchy.lock
  omarchy plugin enable omarchy.polkit
  omarchy restart shell
  omarchy-shell lock status | jq -e '.passwordPam' >/dev/null ||
    echo "WARNING: password lock not confirmed. Stay logged in and run omaface doctor." >&2
  exit 1
}

case ${1:-} in
  --view-only) apply_view; exit 0 ;;
  --check) verify && echo "omaFace lock, password fallback and polkit ready." || fail "omaFace not ready"; exit 0 ;;
  ''|--apply) ;;
  *) fail "Usage: $0 [--apply|--view-only|--check]" ;;
esac
(( EUID != 0 )) || fail "Run as your desktop user."
for tool in jq stow omarchy omarchy-shell; do command -v "$tool" >/dev/null || fail "Missing $tool"; done
omarchy-shell shell ping >/dev/null || fail "Run from an Omarchy session."
if omarchy-shell lock status 2>/dev/null | jq -e '.locked' >/dev/null; then fail "Unlock the session first."; fi
stow --no-folding -d "$root" -t "$HOME" omaface
echo "Setting up omaFace for lock, sudo and polkit. Login stays password-only."
if ! command -v omaface >/dev/null; then
  # Use the same upstream revision as the reference desktop.
  revision=67fd2a65a0a2b7d7c272d9f620ddc22bf35d7743
  checkout=$(mktemp -d)
  git clone https://github.com/L0adn9/omaface.git "$checkout"
  git -C "$checkout" checkout --detach "$revision"
  (cd "$checkout" && ./install.sh)
  hash -r
fi
if [[ ! -f $plugin/manifest.json || ! -f /etc/pam.d/omaface-lock ]] || ! omaface status --json | jq -e '.service' >/dev/null; then
  omaface setup
fi
apply_view
status=$(omaface status --json)
if ! jq -e '.places | .lock and .sudo and .polkit' <<<"$status" >/dev/null; then
  omaface enable lock sudo polkit
fi
if jq -e '.places.login' <<<"$status" >/dev/null; then omaface disable login; fi
if jq -e '.appearances | length == 0' <<<"$status" >/dev/null; then omaface enroll; fi
omaface ready lock || fail "Face unlock unavailable. Run omaface doctor."
registry=$(omarchy plugin list --json)
jq -e --arg id "$id" 'any(.[]; .id == $id)' <<<"$registry" >/dev/null || fail "omaFace plugin missing. Run omaface setup."
trap fallback EXIT
trap 'exit 1' INT TERM
for other in fabi.lock omarchy.lock omarchy.polkit; do
  if enabled "$other" "$registry"; then omarchy plugin disable "$other"; fi
done
omarchy plugin enable "$id"
omarchy restart shell
for attempt in {1..20}; do
  if verify; then
    trap - EXIT INT TERM
    echo "omaFace and password lock ready. Run omaface test to check recognition."
    exit 0
  fi
  sleep 0.5
done
fail "Could not verify the active lock provider."
