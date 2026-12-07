#!/bin/bash
# Builds Capline.app into ./build without needing Xcode.
# Usage: scripts/build-app.sh [debug|release] [--install]
# --install also replaces the copy in /Applications, so Spotlight and the
# Dock open the fresh build rather than an older copy.
#
# This fork ships as "Capline", bundle ID tech.nakli.Capline, inside the App
# Sandbox (scripts/Capline.entitlements) so the same build can go to the Mac
# App Store. The source keeps "Tendedero", so upstream merges stay clean; the
# menus take the name from CFBundleDisplayName (Localization.swift).
set -euo pipefail
cd "$(dirname "$0")/.."

CONFIG="release"
INSTALL=0
for arg in "$@"; do
  case "$arg" in
    --install) INSTALL=1 ;;
    *) CONFIG="$arg" ;;
  esac
done
NAME="Capline"
BUNDLE_ID="tech.nakli.Capline"
ENTITLEMENTS="scripts/Capline.entitlements"
APP="build/$NAME.app"
VERSION="1.0.0"
# Raise BUILD for every upload to App Store Connect; it refuses a repeat.
BUILD="2"

# Builds one architecture and prints the binary's path.
# The Command Line Tools for macOS 27 ship an SDK whose SwiftUI needs a macro
# plugin they do not include. If the default SDK fails, fall back to the
# newest macOS 26 SDK installed alongside it.
build_arch() {
  local triple="$1-apple-macosx14.0"
  if [ -z "${SDKROOT:-}" ] && ! swift build -c "$CONFIG" --triple "$triple" >&2; then
    FALLBACK="$(ls -d /Library/Developer/CommandLineTools/SDKs/MacOSX26*.sdk 2>/dev/null | sort -V | tail -1)"
    if [ -z "$FALLBACK" ]; then exit 1; fi
    echo "Retrying with $FALLBACK" >&2
    export SDKROOT="$FALLBACK"
  fi
  if [ -n "${SDKROOT:-}" ]; then swift build -c "$CONFIG" --triple "$triple" >&2; fi
  cp "$(swift build -c "$CONFIG" --triple "$triple" --show-bin-path)/Tendedero" "$OUT/Tendedero-$1"
}

# A universal binary, so it runs on Apple silicon and on Intel Macs, from
# macOS 14 Sonoma onwards.
OUT="$(mktemp -d)"
build_arch arm64
build_arch x86_64
lipo -create "$OUT/Tendedero-arm64" "$OUT/Tendedero-x86_64" -output "$OUT/Tendedero"
BIN="$OUT/Tendedero"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$NAME"

# Icon
WORK="$(mktemp -d)"
swift scripts/make-icon.swift "$WORK/icon.png"
ICONSET="$WORK/Tendedero.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s "$WORK/icon.png" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$WORK/icon.png" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/Tendedero.icns"
rm -rf "$WORK"

# Translations: one folder per language, listed in Info.plist so macOS knows
# which languages the app speaks.
LANGUAGES=""
for dir in Sources/Tendedero/Resources/*.lproj; do
  cp -R "$dir" "$APP/Contents/Resources/"
  LANGUAGES="$LANGUAGES<string>$(basename "$dir" .lproj)</string>"
done

# The MIT licence asks for its notice in every copy, the App Store one included.
cp LICENSE "$APP/Contents/Resources/LICENSE.txt"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>${NAME}</string>
  <key>CFBundleDisplayName</key><string>${NAME}</string>
  <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
  <key>CFBundleExecutable</key><string>${NAME}</string>
  <key>CFBundleIconFile</key><string>Tendedero</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>${VERSION}</string>
  <key>CFBundleVersion</key><string>${BUILD}</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array>${LANGUAGES}</array>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <!-- The app makes no network connections, so it uses no encryption to declare. -->
  <key>ITSAppUsesNonExemptEncryption</key><false/>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <!-- The line is a small thing to keep in memory: malloc keeps its small
       allocations in fewer, fuller pages instead of many half-empty ones. -->
  <key>LSEnvironment</key>
  <dict>
    <key>MallocSpaceEfficient</key>
    <string>1</string>
  </dict>
  <key>NSDesktopFolderUsageDescription</key>
  <string>${NAME} watches the folder where macOS saves your screenshots so it can hang them on the line.</string>
  <key>NSDocumentsFolderUsageDescription</key>
  <string>${NAME} watches the folder you chose so it can hang new images on the line.</string>
  <key>NSDownloadsFolderUsageDescription</key>
  <string>${NAME} watches the folder you chose so it can hang new images on the line.</string>
</dict>
</plist>
PLIST

# Sign with a Developer ID when one is in the keychain (or SIGN_IDENTITY is
# set), with the hardened runtime and a secure timestamp that notarization
# requires. Without one, sign ad hoc so the app still runs locally.
IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Developer ID Application/{print $2; exit}')}"
if [ -n "$IDENTITY" ]; then
  codesign --force --options runtime --timestamp --entitlements "$ENTITLEMENTS" --sign "$IDENTITY" "$APP"
  echo "Signed with $IDENTITY"
else
  codesign --force --deep --entitlements "$ENTITLEMENTS" --sign - "$APP" >/dev/null
  echo "Signed ad hoc (no Developer ID found)"
fi
echo "Built $APP"

# Quit the running copy and move the new build into /Applications. Moved,
# not copied: a second copy in ./build shares the bundle ID and shows up in
# Spotlight as well. Relaunch only if it was running before.
if [ "$INSTALL" = 1 ]; then
  DEST="/Applications/$NAME.app"
  LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
  # An ID that Launch Services no longer knows is an error here, not "false".
  running() { [ "$(osascript -e "application id \"$1\" is running" 2>/dev/null)" = true ]; }
  WAS_RUNNING=0
  if running "$BUNDLE_ID"; then
    WAS_RUNNING=1
    osascript -e "quit app id \"$BUNDLE_ID\"" >/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do running "$BUNDLE_ID" || break; sleep 0.5; done
    if running "$BUNDLE_ID"; then echo "$NAME did not quit; not installing" >&2; exit 1; fi
  fi
  for stale in "$DEST" "$APP"; do "$LSREGISTER" -u "$stale" 2>/dev/null || true; done
  rm -rf "$DEST"
  mv "$APP" "$DEST"
  "$LSREGISTER" -f "$DEST"
  mdimport "$DEST" 2>/dev/null || true
  echo "Installed $DEST"
  if [ "$WAS_RUNNING" = 1 ]; then open "$DEST"; fi
fi
