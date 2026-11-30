#!/bin/bash
# Builds Capline.pkg for the Mac App Store and checks it with Apple's validator.
# Usage: scripts/make-appstore.sh [--upload]
#
# Needs, in the environment:
#   PROFILE        path to the "Mac App Store" provisioning profile for tech.nakli.Capline
#   ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
#                  an App Store Connect API key (role App Manager or higher)
# and in the keychain an "Apple Distribution" identity and a "3rd Party Mac
# Developer Installer" identity for the same team. Override them with
# APP_IDENTITY and INSTALLER_IDENTITY.
# --upload sends the package to App Store Connect after it validates. An upload
# only adds a build to the app's record; submitting it for review is separate.
set -euo pipefail
cd "$(dirname "$0")/.."

UPLOAD=0
[ "${1:-}" = "--upload" ] && UPLOAD=1
: "${PROFILE:?set PROFILE to the Mac App Store provisioning profile}"
: "${ASC_KEY_ID:?}" "${ASC_ISSUER_ID:?}" "${ASC_KEY_PATH:?}"
APP_IDENTITY="${APP_IDENTITY:-Apple Distribution}"
INSTALLER_IDENTITY="${INSTALLER_IDENTITY:-3rd Party Mac Developer Installer}"
NAME="Capline"
APP="build/$NAME.app"
PKG="build/$NAME.pkg"

scripts/build-app.sh release

# The profile's entitlements name the team and the app; the signature must
# carry the same two values, added to the sandbox entitlements.
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
security cms -D -i "$PROFILE" > "$WORK/profile.plist"
TEAM="$(/usr/libexec/PlistBuddy -c 'Print :TeamIdentifier:0' "$WORK/profile.plist")"
APP_ID="$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.application-identifier' "$WORK/profile.plist")"
cp scripts/Capline.entitlements "$WORK/appstore.entitlements"
/usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $APP_ID" "$WORK/appstore.entitlements"
/usr/libexec/PlistBuddy -c "Add :com.apple.developer.team-identifier string $TEAM" "$WORK/appstore.entitlements"

cp "$PROFILE" "$APP/Contents/embedded.provisionprofile"
# Every file readable by everyone: App Store validation refuses owner-only
# files (error 90255), and a profile copied from a private folder is one.
chmod -R a+rX "$APP"
codesign --force --options runtime --timestamp --entitlements "$WORK/appstore.entitlements" \
  --sign "$APP_IDENTITY" "$APP"
codesign --verify --strict --verbose=2 "$APP"

rm -f "$PKG"
productbuild --component "$APP" /Applications --sign "$INSTALLER_IDENTITY" "$PKG"
echo "Built $PKG"

AUTH=(--apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID" --p8-file-path "$ASC_KEY_PATH")
xcrun altool --validate-app "$PKG" -t macos "${AUTH[@]}"
if [ "$UPLOAD" = 1 ]; then
  xcrun altool --upload-package "$PKG" -t macos "${AUTH[@]}"
fi
