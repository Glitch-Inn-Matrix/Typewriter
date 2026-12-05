#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

APP_NAME="Typewriter Notes"
BUNDLE_DIR="$ROOT_DIR/dist/${APP_NAME}.app"
CONTENTS_DIR="$BUNDLE_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

UNIVERSAL=false
MAKE_ZIP=false
VERSION="${APP_VERSION:-1.0.0}"

for arg in "$@"; do
  case "$arg" in
    --universal) UNIVERSAL=true ;;
    --zip) MAKE_ZIP=true ;;
    --version=*) VERSION="${arg#*=}" ;;
  esac
done

echo "Building TypewriterNotes release binary (version $VERSION, universal=$UNIVERSAL)..."
if [ "$UNIVERSAL" = true ]; then
  swift build -c release --arch arm64 --arch x86_64
  BIN_PATH="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/TypewriterNotes"
else
  swift build -c release
  BIN_PATH="$(swift build -c release --show-bin-path)/TypewriterNotes"
fi

rm -rf "$BUNDLE_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH" "$MACOS_DIR/TypewriterNotes"
chmod +x "$MACOS_DIR/TypewriterNotes"

ICONSET_DIR="$ROOT_DIR/dist/AppIcon.iconset"
rm -rf "$ICONSET_DIR"
swift "$ROOT_DIR/scripts/generate_icon.swift" "$ICONSET_DIR"
iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
rm -rf "$ICONSET_DIR"

cat > "$CONTENTS_DIR/Info.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>TypewriterNotes</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.typewriternotes.mac</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Typewriter Notes</string>
    <key>CFBundleDisplayName</key>
    <string>Typewriter Notes</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 Akhalaq Monis. Released under the MIT License.</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$BUNDLE_DIR" >/dev/null 2>&1 || true

echo "Packaged successfully: $BUNDLE_DIR"

if [ "$MAKE_ZIP" = true ]; then
  ZIP_PATH="$ROOT_DIR/dist/Typewriter-Notes-macOS.zip"
  rm -f "$ZIP_PATH" "${ZIP_PATH}.sha256"
  ditto -c -k --sequesterRsrc --keepParent "$BUNDLE_DIR" "$ZIP_PATH"
  (cd "$ROOT_DIR/dist" && shasum -a 256 "Typewriter-Notes-macOS.zip" > "Typewriter-Notes-macOS.zip.sha256")
  echo "Created release archive: $ZIP_PATH"
fi
