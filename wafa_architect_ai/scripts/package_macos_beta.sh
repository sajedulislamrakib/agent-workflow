#!/usr/bin/env bash
# Builds a distributable macOS beta: Flutter release build + bundled engine
# + code signing + DMG. Notarization runs only when NOTARIZE=1 and Apple
# credentials are supplied (see docs/PACKAGING.md).
#
# Usage: scripts/package_macos_beta.sh [release|debug]   (default: release)
# Env:   CODESIGN_IDENTITY   e.g. "Developer ID Application: Wafa Tech Lab (TEAMID)"
#                            default "-" = ad-hoc (local verification only)
#        NOTARIZE=1 APPLE_ID=... APPLE_TEAM_ID=... APPLE_APP_PASSWORD=...
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODE="${1:-release}"
case "$MODE" in
  release) MODE_DIR="Release" ;;
  debug) MODE_DIR="Debug" ;;
  *) echo "mode must be release or debug" >&2; exit 1 ;;
esac
IDENTITY="${CODESIGN_IDENTITY:--}"
APP_NAME="wafa_architect_ai.app"
APP="$ROOT/build/macos/Build/Products/$MODE_DIR/$APP_NAME"
DMG_DIR="$ROOT/build/macos/dmg"
DMG="$DMG_DIR/WafaArchitectAI-beta.dmg"

echo "== flutter build macos --$MODE =="
(cd "$ROOT" && flutter build macos --"$MODE")
[ -d "$APP" ] || { echo "app not found after build: $APP" >&2; exit 1; }

echo "== bundling engine =="
"$ROOT/scripts/bundle_engine.sh" "$APP"

echo "== signing (identity: $IDENTITY) =="
# Nested binaries first, then the app itself (hardened runtime for notarization).
codesign --force --sign "$IDENTITY" "$APP/Contents/Resources/engine/node" 2>/dev/null || true
if [ "$MODE" = "release" ]; then
  codesign --force --options runtime --timestamp \
    --entitlements "$ROOT/macos/Runner/Release.entitlements" \
    --sign "$IDENTITY" "$APP"
else
  codesign --force --sign "$IDENTITY" "$APP"
fi
codesign --verify --deep --strict "$APP"

echo "== creating DMG =="
rm -rf "$DMG_DIR"
mkdir -p "$DMG_DIR/staging"
cp -R "$APP" "$DMG_DIR/staging/"
ln -s /Applications "$DMG_DIR/staging/Applications"
hdiutil create -volname "WafaArchitectAI" -srcfolder "$DMG_DIR/staging" \
  -ov -format UDZO "$DMG" >/dev/null
echo "DMG: $DMG ($(du -h "$DMG" | cut -f1))"

if [ "${NOTARIZE:-0}" = "1" ]; then
  : "${APPLE_ID:?NOTARIZE=1 requires APPLE_ID}"
  : "${APPLE_TEAM_ID:?NOTARIZE=1 requires APPLE_TEAM_ID}"
  : "${APPLE_APP_PASSWORD:?NOTARIZE=1 requires APPLE_APP_PASSWORD}"
  echo "== notarizing =="
  xcrun notarytool submit "$DMG" \
    --apple-id "$APPLE_ID" --team-id "$APPLE_TEAM_ID" \
    --password "$APPLE_APP_PASSWORD" --wait
  xcrun stapler staple "$DMG"
  echo "NOTARIZED: $DMG"
else
  echo "notarization skipped (set NOTARIZE=1 with Apple credentials)"
fi
