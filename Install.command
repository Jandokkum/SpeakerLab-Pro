#!/bin/bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
STAGING=""
BACKUP=""

pause_before_exit() {
  if [[ -t 0 ]]; then
    echo
    read -r -p "Druk op Enter om dit venster te sluiten… " _ || true
  fi
}
cleanup() {
  [[ -n "$STAGING" && -d "$STAGING" ]] && rm -rf "$STAGING"
  # Restore the previous installation if the final move failed.
  if [[ -n "$BACKUP" && -d "$BACKUP" ]]; then
    DEST="${BACKUP%.previous.*}"
    if [[ ! -e "$DEST" ]]; then
      mv "$BACKUP" "$DEST" || true
    fi
  fi
}
trap 'cleanup; pause_before_exit' EXIT

fail() { printf "\nInstallatie gestopt: %s\n" "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Darwin" ]] || fail "Dit installatieprogramma werkt alleen op macOS."

macos_version="$(/usr/bin/sw_vers -productVersion)"
macos_major="${macos_version%%.*}"
[[ "$macos_major" =~ ^[0-9]+$ ]] || fail "Kan de macOS-versie niet bepalen ($macos_version)."
(( macos_major >= 13 )) || fail "SpeakerLab Pro vereist macOS 13 of nieuwer. Deze Mac heeft macOS $macos_version."

if ! command -v swift >/dev/null 2>&1 || ! xcrun --sdk macosx --show-sdk-path >/dev/null 2>&1; then
  echo "De Apple-ontwikkelhulpmiddelen ontbreken."
  echo "macOS opent nu de installatie van Command Line Tools als die beschikbaar is."
  xcode-select --install || true
  echo
  echo "Voltooi de installatie en start daarna Install.command opnieuw."
  exit 1
fi

swift_version="$(swift --version | head -n 1)"
echo "macOS $macos_version — $swift_version"
echo "SpeakerLab Pro 1.3 wordt nu gebouwd. Dit kan enkele minuten duren."
"$ROOT/scripts/build-macos-app.sh"

APP="$ROOT/SpeakerLab Pro.app"
[[ -x "$APP/Contents/MacOS/SpeakerLabPro" ]] || fail "De gebouwde app is niet compleet."
/usr/bin/codesign --verify --deep --strict "$APP" || fail "De app-handtekening kon niet worden gecontroleerd."

if [[ -w "/Applications" ]]; then
  APP_DIR="/Applications"
else
  APP_DIR="$HOME/Applications"
  mkdir -p "$APP_DIR"
fi
DEST="$APP_DIR/SpeakerLab Pro.app"
STAGING="$APP_DIR/.SpeakerLab Pro.installing.$$"
BACKUP=""

rm -rf "$STAGING"
/usr/bin/ditto "$APP" "$STAGING"
/usr/bin/codesign --verify --deep --strict "$STAGING" || fail "De gekopieerde app kon niet worden gecontroleerd."
[[ -x "$STAGING/Contents/MacOS/SpeakerLabPro" ]] || fail "Kopiëren naar de installatiemap is niet gelukt."

if [[ -e "$DEST" ]]; then
  BACKUP="$DEST.previous.$(date +%Y%m%d-%H%M%S)"
  mv "$DEST" "$BACKUP" || fail "De bestaande installatie kon niet veilig worden bewaard."
fi
if ! mv "$STAGING" "$DEST"; then
  fail "De nieuwe app kon niet worden geplaatst. De vorige installatie wordt teruggezet."
fi
STAGING=""

if [[ -n "$BACKUP" && -d "$BACKUP" ]]; then
  rm -rf "$BACKUP"
  BACKUP=""
fi

echo
echo "Installatie voltooid: $DEST"
echo "SpeakerLab Pro wordt nu gestart."
/usr/bin/open "$DEST"
