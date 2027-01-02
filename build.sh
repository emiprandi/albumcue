#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="AlbumCue"
CONFIG="release"
INSTALL=false

for arg in "$@"; do
    case "$arg" in
        --debug) CONFIG="debug" ;;
        --install) INSTALL=true ;;
    esac
done

# Keep the deployment target separate from the linked SDK. Some SwiftPM
# builds record the minimum OS as both, triggering legacy system styling.
MIN_OS="$(plutil -extract LSMinimumSystemVersion raw Resources/Info.plist)"
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"
swift build -c "$CONFIG" -Xlinker -platform_version -Xlinker macos \
    -Xlinker "$MIN_OS" -Xlinker "$SDK_VERSION"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"
APP="dist/$APP_NAME.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/$APP_NAME" "$APP/Contents/MacOS/$APP_NAME"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# Build AppIcon.icns from Resources/icon.png
ICONSET="$APP/Contents/Resources/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" Resources/icon.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z "$double" "$double" Resources/icon.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET"

codesign --force --sign - "$APP"

if [ "$INSTALL" = true ]; then
    rm -rf "/Applications/$APP_NAME.app"
    cp -R "$APP" "/Applications/$APP_NAME.app"
    echo "Installed to /Applications/$APP_NAME.app"
fi

echo "Built $APP"
