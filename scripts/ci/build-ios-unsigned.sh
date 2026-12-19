#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

BUILD_DIR="$ROOT/build/ci"
DIST_DIR="$ROOT/dist"
APP_PATH="$BUILD_DIR/Build/Products/Release-iphoneos/Inra.app"
ENTITLEMENTS="$ROOT/Inra/Inra.entitlements"
IPA_NAME="Inra-M0-unsigned.ipa"

rm -rf "$BUILD_DIR"
mkdir -p "$DIST_DIR"

echo "== Toolchain =="
xcodebuild -version
sw_vers

echo "== Build for generic iOS device without signing =="
xcodebuild \
  -project Inra.xcodeproj \
  -scheme Inra \
  -configuration Release \
  -sdk iphoneos \
  -destination "generic/platform=iOS" \
  -derivedDataPath "$BUILD_DIR" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM="" \
  build

test -d "$APP_PATH"
test -f "$ENTITLEMENTS"

echo "== Embed a placeholder ad-hoc signature carrying the HealthKit entitlement =="
# Sideloadly and similar re-signers read requested capabilities from the
# existing signature. An unsigned binary has no entitlements, so sign it
# ad-hoc first; Sideloadly then has to ask Apple for the same capabilities
# under the user's own free Apple ID.
codesign \
  --force \
  --sign - \
  --entitlements "$ENTITLEMENTS" \
  --generate-entitlement-der \
  --timestamp=none \
  "$APP_PATH"

echo "== Entitlements embedded in placeholder signature =="
codesign -d --entitlements :- "$APP_PATH" 2>&1 || true

rm -rf "$DIST_DIR/Payload"
mkdir -p "$DIST_DIR/Payload"
cp -R "$APP_PATH" "$DIST_DIR/Payload/Inra.app"
rm -f "$DIST_DIR/$IPA_NAME" "$DIST_DIR/$IPA_NAME.sha256"
(
  cd "$DIST_DIR"
  /usr/bin/zip -qry "$IPA_NAME" Payload
)

shasum -a 256 "$DIST_DIR/$IPA_NAME" | tee "$DIST_DIR/$IPA_NAME.sha256"
ls -lh "$DIST_DIR/$IPA_NAME"
