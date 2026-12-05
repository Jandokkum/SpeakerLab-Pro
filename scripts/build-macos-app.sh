#!/bin/bash
set -Eeuo pipefail

[[ "$(uname -s)" == "Darwin" ]] || { echo "Fout: dit script moet op macOS worden uitgevoerd." >&2; exit 1; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/SpeakerLab Pro.app"
EXECUTABLE="$ROOT/.build/release/SpeakerLabPro"

command -v swift >/dev/null 2>&1 || { echo "Fout: Swift ontbreekt. Installeer Xcode of Command Line Tools." >&2; exit 1; }
xcrun --sdk macosx --show-sdk-path >/dev/null 2>&1 || { echo "Fout: de macOS SDK ontbreekt. Installeer Xcode of Command Line Tools." >&2; exit 1; }

cd "$ROOT"
echo "SpeakerLab Pro 1.3 wordt gebouwd…"
BUILD_ARGS=(-c release --product SpeakerLabPro)
if [[ -n "${SPEAKERLAB_BUILD_TRIPLE:-}" ]]; then
  BUILD_ARGS+=(--triple "$SPEAKERLAB_BUILD_TRIPLE")
fi
swift build "${BUILD_ARGS[@]}"
[[ -x "$EXECUTABLE" ]] || { echo "Fout: executable niet gevonden: $EXECUTABLE" >&2; exit 1; }

TMP_APP="$ROOT/.SpeakerLab Pro.app.building.$$"
trap 'rm -rf "$TMP_APP"' EXIT
mkdir -p "$TMP_APP/Contents/MacOS"
/usr/bin/install -m 755 "$EXECUTABLE" "$TMP_APP/Contents/MacOS/SpeakerLabPro"
cat > "$TMP_APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>SpeakerLab Pro</string>
    <key>CFBundleDisplayName</key><string>SpeakerLab Pro</string>
    <key>CFBundleIdentifier</key><string>nl.speakerlab.pro</string>
    <key>CFBundleExecutable</key><string>SpeakerLabPro</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleShortVersionString</key><string>1.3</string>
    <key>CFBundleVersion</key><string>3</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
    <key>NSApplicationSupportsSecureRestorableState</key><true/>
    <key>CFBundleSupportedPlatforms</key>
    <array><string>MacOSX</string></array>
</dict>
</plist>
PLIST
/usr/bin/plutil -lint "$TMP_APP/Contents/Info.plist" >/dev/null
/usr/bin/codesign --force --deep --sign - "$TMP_APP"
/usr/bin/codesign --verify --deep --strict "$TMP_APP"
rm -rf "$APP"
mv "$TMP_APP" "$APP"
trap - EXIT
echo
echo "De app is gebouwd: $APP"
