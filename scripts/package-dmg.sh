#!/bin/bash
set -Eeuo pipefail

[[ "$(uname -s)" == "Darwin" ]] || { echo "Fout: DMG-verpakking vereist macOS." >&2; exit 1; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/SpeakerLab Pro.app"
VERSION="${SPEAKERLAB_VERSION:-1.3}"
ARCH="${SPEAKERLAB_ARCH:-$(uname -m)}"
OUT="$ROOT/SpeakerLabPro-${VERSION}-macOS-${ARCH}.dmg"

[[ -d "$APP" ]] || { echo "Fout: app-bundel ontbreekt. Voer eerst scripts/build-macos-app.sh uit." >&2; exit 1; }
command -v hdiutil >/dev/null 2>&1 || { echo "Fout: hdiutil ontbreekt." >&2; exit 1; }
/usr/bin/codesign --verify --deep --strict "$APP"
rm -f "$OUT"
/usr/bin/hdiutil create -volname "SpeakerLab Pro ${VERSION}" -srcfolder "$APP" -ov -format UDZO "$OUT"
/usr/bin/hdiutil verify "$OUT"
echo "DMG gemaakt en geverifieerd: $OUT"
