#!/usr/bin/env bash
#
# Builds a distributable macOS .app bundle and .dmg installer for Task Plan Dashboard.
#
# Usage: ./packaging/build_release.sh [version]
#
set -euo pipefail

APP_EXECUTABLE="TaskPlanDashboard"
APP_DISPLAY_NAME="Task Plan Dashboard"
BUNDLE_ID="com.wbr.taskplandashboard"
VERSION="${1:-1.0.0}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG="$ROOT/packaging"
RELEASE_BIN="$ROOT/.build/release/$APP_EXECUTABLE"
DIST="$ROOT/dist"
APP="$DIST/$APP_EXECUTABLE.app"

echo "==> Cleaning dist/"
rm -rf "$DIST"
mkdir -p "$DIST"

echo "==> Preparing app icon (.icns)"
SQUARE="$PKG/AppIcon-1024.png"
# Center-crop the source artwork to a square, then normalize to 1024x1024.
sips -c 1024 1024 "$PKG/AppIcon-source.png" --out "$SQUARE" >/dev/null

ICONSET="$PKG/AppIcon.iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"
sips -z 16 16     "$SQUARE" --out "$ICONSET/icon_16x16.png"      >/dev/null
sips -z 32 32     "$SQUARE" --out "$ICONSET/icon_16x16@2x.png"   >/dev/null
sips -z 32 32     "$SQUARE" --out "$ICONSET/icon_32x32.png"      >/dev/null
sips -z 64 64     "$SQUARE" --out "$ICONSET/icon_32x32@2x.png"   >/dev/null
sips -z 128 128   "$SQUARE" --out "$ICONSET/icon_128x128.png"    >/dev/null
sips -z 256 256   "$SQUARE" --out "$ICONSET/icon_128x128@2x.png" >/dev/null
sips -z 256 256   "$SQUARE" --out "$ICONSET/icon_256x256.png"    >/dev/null
sips -z 512 512   "$SQUARE" --out "$ICONSET/icon_256x256@2x.png" >/dev/null
sips -z 512 512   "$SQUARE" --out "$ICONSET/icon_512x512.png"    >/dev/null
sips -z 1024 1024 "$SQUARE" --out "$ICONSET/icon_512x512@2x.png" >/dev/null
iconutil -c icns "$ICONSET" -o "$PKG/AppIcon.icns"

echo "==> Building release binary"
( cd "$ROOT" && swift build -c release )

echo "==> Assembling $APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$RELEASE_BIN" "$APP/Contents/MacOS/$APP_EXECUTABLE"
cp "$PKG/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>$APP_DISPLAY_NAME</string>
    <key>CFBundleDisplayName</key>
    <string>$APP_DISPLAY_NAME</string>
    <key>CFBundleExecutable</key>
    <string>$APP_EXECUTABLE</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>$VERSION</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.productivity</string>
</dict>
</plist>
PLIST

echo "==> Ad-hoc code signing"
codesign --force --deep --sign - "$APP"

echo "==> Creating .dmg"
STAGE="$DIST/dmg-stage"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
DMG="$DIST/$APP_EXECUTABLE-$VERSION.dmg"
hdiutil create -volname "$APP_DISPLAY_NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGE"

echo ""
echo "Done:"
echo "  App: $APP"
echo "  DMG: $DMG"
