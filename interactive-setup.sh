#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$ROOT_DIR/scripts"

case "$(uname -s)" in
  Darwin) platform=macos ;;
  Linux)
    if [[ ! -r /etc/os-release ]]; then
      echo 'Linux-Distribution konnte nicht erkannt werden (/etc/os-release fehlt).' >&2
      exit 1
    fi
    # shellcheck disable=SC1091
    . /etc/os-release
    case "${ID:-}" in
      arch) platform=arch ;;
      ubuntu) platform=ubuntu ;;
      *)
        echo "Nicht unterstützte Linux-Distribution: ${ID:-unbekannt}. Unterstützt: Arch, Ubuntu." >&2
        exit 1
        ;;
    esac
    ;;
  *)
    echo "Nicht unterstützte Plattform: $(uname -s). Unterstützt: macOS, Arch, Ubuntu." >&2
    exit 1
    ;;
esac

# Auswahl aus allen vorhandenen Installationsskripten für diese Plattform.
programs=()
items=()
for installer in "$SCRIPTS_DIR"/*-"$platform".sh; do
  [[ -f "$installer" ]] || continue
  program="${installer##*/}"
  program="${program%-"$platform".sh}"
  [[ -d "$ROOT_DIR/$program" ]] || continue
  programs+=("$program")
  items+=("$program" "$program" OFF)
done

if (( ${#programs[@]} == 0 )); then
  echo "Keine passenden Installationsskripte für $platform gefunden." >&2
  exit 1
fi

# Interactive checklist using Bash and terminal escape sequences only.
# Arrow keys move, Space toggles, Enter confirms, and q/Esc cancels.
if [[ ! -t 0 || ! -t 1 ]]; then
  echo 'Die interaktive Auswahl benötigt ein Terminal.' >&2
  exit 1
fi

original_tty=$(stty -g)
cleanup() {
  stty "$original_tty" 2>/dev/null || true
  printf '\033[?1006l\033[?1000l\033[?25h\033[?1049l'
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

checked=()
for _ in "${programs[@]}"; do checked+=(0); done
cursor=0

draw_checklist() {
  printf '\033[2J\033[H'
  printf 'Setup für %s\n' "$platform"
  printf 'Pfeile: navigieren   Leertaste: auswählen   Enter: starten   q: abbrechen\n\n'
  for i in "${!programs[@]}"; do
    marker=' '
    [[ "${checked[$i]}" == 1 ]] && marker='x'
    pointer=' '
    (( i == cursor )) && pointer='>'
    printf '%s [%s] %s\n' "$pointer" "$marker" "${programs[$i]}"
  done
  printf '\nMit Enter werden Installation und Stow-Verknüpfung ausgeführt.\n'
}

toggle_current() {
  if [[ "${checked[$cursor]}" == 1 ]]; then
    checked[$cursor]=0
  else
    checked[$cursor]=1
  fi
}

stty -echo -icanon min 1 time 0
printf '\033[?1049h\033[?25l\033[?1000h\033[?1006h'

while true; do
  draw_checklist
  IFS= read -r -s -n 1 key
  case "$key" in
    $'\n'|$'\r') break ;;
    ' ') toggle_current ;;
    q|Q) echo 'Auswahl abgebrochen.'; exit 0 ;;
    $'\033')
      # Decode arrow keys and SGR mouse clicks. A short timeout distinguishes
      # a standalone Escape key from the beginning of an escape sequence.
      if IFS= read -r -s -n 1 -t 0.05 key && [[ "$key" == '[' ]]; then
        if IFS= read -r -s -n 1 -t 0.05 key; then
          case "$key" in
            A) (( cursor > 0 )) && ((cursor--)) ;;
            B) (( cursor + 1 < ${#programs[@]} )) && ((cursor++)) ;;
            '<')
              mouse=''
              while IFS= read -r -s -n 1 -t 0.05 key; do
                [[ "$key" == M || "$key" == m ]] && break
                mouse+="$key"
              done
              if [[ "$key" == M && "$mouse" =~ ^[0-9]+\;[0-9]+\;[0-9]+$ ]]; then
                IFS=';' read -r button mouse_x mouse_y <<< "$mouse"
                row=$((mouse_y - 4))
                if (( button % 4 == 0 && row >= 0 && row < ${#programs[@]} )); then
                  cursor=$row
                  toggle_current
                fi
              fi
              ;;
          esac
        fi
      fi
      ;;
  esac
done

selected=()
for i in "${!programs[@]}"; do
  [[ "${checked[$i]}" == 1 ]] && selected+=("${programs[$i]}")
done

if (( ${#selected[@]} == 0 )); then
  echo 'Keine Programme ausgewählt.'
  exit 0
fi

# Restore normal terminal handling before running package managers.
cleanup
trap - EXIT

if ! command -v stow >/dev/null 2>&1; then
  echo 'GNU Stow wird benötigt und wird jetzt installiert.'
  case "$platform" in
    macos)
      command -v brew >/dev/null 2>&1 || { echo 'Homebrew wird für die Stow-Installation benötigt.' >&2; exit 1; }
      brew install stow
      ;;
    arch) sudo pacman -S --needed stow ;;
    ubuntu)
      sudo apt-get update
      sudo apt-get install stow
      ;;
  esac
fi

for program in "${selected[@]}"; do
  installer="$SCRIPTS_DIR/$program-$platform.sh"
  [[ -f "$installer" ]] || { echo "Installationsscript fehlt: $installer" >&2; exit 1; }

  echo "==> Installiere $program ($platform)"
  bash "$installer"

  echo "==> Verknüpfe $program mit ~/.config"
  stow --dir="$ROOT_DIR" --target="$HOME" "$program"
done

echo 'Setup abgeschlossen.'
