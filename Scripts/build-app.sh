#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/Rule34Browser.app"
ICONSET="$ROOT/.build/Rule34Browser.iconset"

swift build -c release --package-path "$ROOT"
BUILD_DIR="$(swift build -c release --show-bin-path --package-path "$ROOT")"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"
cp "$BUILD_DIR/Rule34Browser" "$APP/Contents/MacOS/Rule34Browser"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp -R "$BUILD_DIR/Rule34Browser_Rule34Browser.bundle/." "$APP/Contents/Resources/"
chmod +x "$APP/Contents/MacOS/Rule34Browser"
swift "$ROOT/Scripts/generate-app-icon.swift" \
    "$ROOT/Sources/Rule34Browser/Resources/Rule34Mascot.svg" \
    "$ICONSET" \
    "$APP/Contents/Resources/Rule34Mascot.icns"

printf 'Built %s\n' "$APP"
