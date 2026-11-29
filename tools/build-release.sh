#!/bin/bash
# Builds Feder4Mac for release and packs it into dist/Feder4Mac-<version>.dmg.
# Locally signed (ad hoc), Apple Silicon only, no paid developer account needed.
# Usage (from anywhere):  tools/build-release.sh
set -euo pipefail
cd "$(dirname "$0")/.."

PROJECT=Feder4Mac.xcodeproj
SCHEME=Feder4Mac
BUILD_DIR=build/release

VERSION=$(xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release -showBuildSettings 2>/dev/null \
    | awk '/ MARKETING_VERSION = / { print $3; exit }')
echo "Building Feder4Mac $VERSION …"

rm -rf "$BUILD_DIR"
xcodebuild -quiet -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
    -derivedDataPath "$BUILD_DIR" -destination 'platform=macOS' build

APP="$BUILD_DIR/Build/Products/Release/Feder4Mac.app"
codesign --verify --deep --strict "$APP"
echo "Signature OK ($(codesign -dv "$APP" 2>&1 | awk -F= '/^Signature/ { print $2 }'))"

# Disk image: the app plus a link to /Applications to drag it onto.
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
ditto "$APP" "$STAGE/Feder4Mac.app"
ln -s /Applications "$STAGE/Applications"

mkdir -p dist
DMG="dist/Feder4Mac-$VERSION.dmg"
rm -f "$DMG"
# Newer macOS replaces "hdiutil create" with "diskutil image"; older ones only have hdiutil.
# UDZO (compressed, read-only) opens on every supported macOS version.
if diskutil image create from --help >/dev/null 2>&1; then
    diskutil image create from --format UDZO --volumeName "Feder4Mac $VERSION" "$STAGE" "$DMG" >/dev/null 2>&1
else
    hdiutil create -volname "Feder4Mac $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO "$DMG" >/dev/null
fi
hdiutil verify "$DMG" >/dev/null

echo "Created $DMG ($(du -h "$DMG" | cut -f1))"
shasum -a 256 "$DMG"
