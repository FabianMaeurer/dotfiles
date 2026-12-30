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
    if command -v pacman >/dev/null 2>&1; then
      platform=arch
    else
      case "${ID:-}" in
        ubuntu) platform=ubuntu ;;
        *)
          echo "Nicht unterstützte Linux-Distribution: ${ID:-unbekannt}. Unterstützt: Arch-basierte Systeme (pacman), Ubuntu." >&2
          exit 1
          ;;
      esac
    fi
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
  # These packages use Omarchy's Lua API, shell or theme files.
  case "$program" in
    alacritty|bash|foot|hypr|omarchy|omaface) [[ -d /usr/share/omarchy ]] || continue ;;
  esac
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
restore_tty() {
  stty "$original_tty" 2>/dev/null || true
  printf '\033[?1006l\033[?1000l\033[?25h'
}
cleanup() {
  restore_tty
  printf '\033[?1049l'
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

checked=()
for _ in "${programs[@]}"; do checked+=(0); done
cursor=0
selection_heading='Setup'
selection_instruction='Enter führt Installation und Stow-Verknüpfung aus.'

draw_checklist() {
  printf '\033[2J\033[H'
  printf '%s für %s\n' "$selection_heading" "$platform"
  printf 'Pfeile: navigieren   Leertaste: auswählen   Enter: starten   q: abbrechen\n\n'
  for i in "${!programs[@]}"; do
    marker=' '
    [[ "${checked[$i]}" == 1 ]] && marker='x'
    pointer=' '
    (( i == cursor )) && pointer='>'
    printf '%s [%s] %s\n' "$pointer" "$marker" "${programs[$i]}"
  done
  printf '\n%s\n' "$selection_instruction"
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
    ''|$'\n'|$'\r') break ;;
    ' ') toggle_current ;;
    q|Q) echo 'Auswahl abgebrochen.'; exit 0 ;;
    $'\033')
      # Decode arrow keys and SGR mouse clicks. A short timeout distinguishes
      # a standalone Escape key from the beginning of an escape sequence.
      if IFS= read -r -s -n 1 -t 0.05 key && [[ "$key" == '[' ]]; then
        if IFS= read -r -s -n 1 -t 0.05 key; then
          case "$key" in
            A) (( cursor > 0 )) && cursor=$((cursor - 1)) ;;
            B) (( cursor + 1 < ${#programs[@]} )) && cursor=$((cursor + 1)) ;;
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

# Keep the checklist's terminal screen for progress output, but restore normal
# keyboard handling before running package managers and installers.
restore_tty
printf '\033[2J\033[H'
trap - EXIT INT TERM

selected=()
for i in "${!programs[@]}"; do
  [[ "${checked[$i]}" == 1 ]] && selected+=("${programs[$i]}")
done

if (( ${#selected[@]} == 0 )); then
  echo '[setup] Enter bestätigt, aber es ist nichts ausgewählt. Mit Leertaste mindestens ein Programm markieren.'
  exit 0
fi
printf '[setup] Auswahl bestätigt: %s\n' "${selected[*]}"

if ! command -v stow >/dev/null 2>&1; then
  echo '[setup] GNU Stow fehlt; Installation wird gestartet.'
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

stow_package() {
  stow --no-folding --ignore='[.]DS_Store$' --dir="$ROOT_DIR" --target="$HOME" "$1"
}

failed=()
for program in "${selected[@]}"; do
  installer="$SCRIPTS_DIR/$program-$platform.sh"
  [[ -f "$installer" ]] || { echo "[setup] Installationsscript fehlt: $installer" >&2; exit 1; }

  echo "[setup] Starte Installation: $program ($platform)"
  if [[ $program != omaface ]]; then bash "$installer"; fi
  echo "[setup] Installation abgeschlossen: $program"

  echo "[setup] Verknüpfe $program mit $HOME"
  if stow_output=$(stow_package "$program" 2>&1); then
    [[ -n "$stow_output" ]] && printf '%s\n' "$stow_output"
    if [[ $program == omaface ]]; then bash "$installer" --apply; fi
    if [[ $program == omarchy ]]; then systemctl --user enable --now airplay-audio.service; fi
    echo "[setup] Verknüpfung abgeschlossen: $program"
  else
    stow_status=$?
    failed+=("$program")
    echo "[setup] Stow fehlgeschlagen für $program (Exit-Code $stow_status):" >&2
    if [[ -n "$stow_output" ]]; then
      printf '%s\n' "$stow_output" >&2
    else
      echo '[setup] Stow hat keine Fehlerdetails ausgegeben.' >&2
    fi
    echo "[setup] Fahre mit dem nächsten Paket fort."
  fi
done

echo '[setup] Erstes Setup abgeschlossen.'
if (( ${#failed[@]} == 0 )); then exit 0; fi
echo '[setup] Wähle Pakete für einen erneuten Stow-Versuch.'

programs=("${failed[@]}")
selection_heading='Stow erneut versuchen'
selection_instruction='Enter sichert kollidierende Dateien unter ~/dotfiles-backup.* und versucht Stow erneut.'
checked=()
for _ in "${programs[@]}"; do checked+=(0); done
cursor=0
stty -echo -icanon min 1 time 0
printf '\033[?25l\033[?1000h\033[?1006h'
trap 'restore_tty' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

while true; do
  draw_checklist
  IFS= read -r -s -n 1 key
  case "$key" in
    ''|$'\n'|$'\r') break ;;
    ' ') toggle_current ;;
    q|Q)
      restore_tty
      trap - EXIT INT TERM
      echo '[setup] Erneuter Stow-Versuch abgebrochen.'
      exit 0
      ;;
    $'\033')
      if IFS= read -r -s -n 1 -t 0.05 key && [[ "$key" == '[' ]]; then
        if IFS= read -r -s -n 1 -t 0.05 key; then
          case "$key" in
            A) (( cursor > 0 )) && cursor=$((cursor - 1)) ;;
            B) (( cursor + 1 < ${#programs[@]} )) && cursor=$((cursor + 1)) ;;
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

restore_tty
printf '\033[2J\033[H'
trap - EXIT INT TERM

retry_selected=()
for i in "${!programs[@]}"; do
  [[ "${checked[$i]}" == 1 ]] && retry_selected+=("${programs[$i]}")
done

if (( ${#retry_selected[@]} == 0 )); then
  echo '[setup] Keine Pakete für den erneuten Stow-Versuch ausgewählt.'
  exit 0
fi
printf '[setup] Erneuter Stow-Versuch für: %s\n' "${retry_selected[*]}"

package_dirs=()
for program in "${retry_selected[@]}"; do
  package_dirs+=("$ROOT_DIR/$program")
done

# Check parent paths before moving anything. Never follow a redirected directory.
while IFS= read -r -d '' dir; do
  target="$HOME/${dir#"$ROOT_DIR"/*/}"
  if [[ -L $target || ( -e $target && ! -d $target ) ]]; then
    echo "Resolve directory conflict first: $target" >&2
    exit 1
  fi
done < <(find "${package_dirs[@]}" -mindepth 1 -type d -print0)

backup=
while IFS= read -r -d '' src; do
  rel=${src#"$ROOT_DIR"/*/}
  target="$HOME/$rel"
  if [[ -L $target && $target -ef $src ]]; then continue; fi
  if [[ -e $target || -L $target ]]; then
    if [[ -d $target && ! -L $target ]]; then
      echo "Unexpected directory: $target" >&2
      exit 1
    fi
    if [[ -z $backup ]]; then
      backup=$(mktemp -d "$HOME/dotfiles-backup.XXXXXXXX")
      echo "Saving existing files in $backup"
    fi
    mkdir -p "$backup/$(dirname "$rel")"
    mv -- "$target" "$backup/$rel"
  fi
done < <(find "${package_dirs[@]}" -type f ! -name .DS_Store -print0)

result=0
for program in "${retry_selected[@]}"; do
  echo "[setup] Wiederhole Stow für $program"
  if stow_output=$(stow_package "$program" 2>&1); then
    [[ -n "$stow_output" ]] && printf '%s\n' "$stow_output"
    if [[ $program == omaface ]]; then bash "$SCRIPTS_DIR/omaface-arch.sh" --apply; fi
    if [[ $program == omarchy ]]; then systemctl --user enable --now airplay-audio.service; fi
    echo "[setup] Erneute Verknüpfung abgeschlossen: $program"
  else
    stow_status=$?
    result=1
    echo "[setup] Stow erneut fehlgeschlagen für $program (Exit-Code $stow_status):" >&2
    if [[ -n "$stow_output" ]]; then
      printf '%s\n' "$stow_output" >&2
    else
      echo '[setup] Stow hat keine Fehlerdetails ausgegeben.' >&2
    fi
    echo '[setup] Fahre mit dem nächsten Paket fort.'
  fi
done

echo '[setup] Setup und erneute Stow-Versuche abgeschlossen.'
exit "$result"
