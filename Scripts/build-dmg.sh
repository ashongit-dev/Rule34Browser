#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/Rule34Browser.app"
DMG="$ROOT/dist/Rule34Browser-1.1.dmg"
STAGING="$ROOT/.build/Rule34Browser-dmg"
RW_DMG="$ROOT/.build/Rule34Browser-1.1-rw.dmg"
VOLUME_NAME="Rule34 Browser Installer"
MOUNT_POINT=""
ICON="$APP/Contents/Resources/Rule34Mascot.icns"
DEVICE=""

cleanup() {
    if [ -n "$DEVICE" ]; then
        hdiutil detach "$DEVICE" -quiet || true
    fi
}
trap cleanup EXIT

"$ROOT/Scripts/build-app.sh"
rm -rf "$STAGING"
mkdir -p "$STAGING/.background"
ditto "$APP" "$STAGING/Rule34 Browser.app"
ln -s /Applications "$STAGING/Applications"
cp "$ICON" "$STAGING/.VolumeIcon.icns"
swift "$ROOT/Scripts/generate-dmg-background.swift" \
    "$ROOT/Sources/Rule34Browser/Resources/Rule34Mascot.svg" \
    "$STAGING/.background/installer-background.png"
SetFile -a C "$STAGING"

rm -f "$RW_DMG" "$DMG"
hdiutil create \
    -srcfolder "$STAGING" \
    -volname "$VOLUME_NAME" \
    -fs HFS+ \
    -format UDRW \
    "$RW_DMG"

ATTACH_OUTPUT="$(hdiutil attach -nobrowse -noverify "$RW_DMG")"
DEVICE="$(printf '%s\n' "$ATTACH_OUTPUT" | awk '/^\/dev\// { print $1; exit }')"
MOUNT_POINT="$(printf '%s\n' "$ATTACH_OUTPUT" | awk -F '\t' '/Apple_HFS/ { print $3; exit }')"
if [ -z "$DEVICE" ]; then
    printf 'Could not identify the mounted disk image device.\n' >&2
    exit 1
fi
if [ -z "$MOUNT_POINT" ]; then
    printf 'Could not identify the mounted disk image volume.\n' >&2
    exit 1
fi
SetFile -a C "$MOUNT_POINT"

if ! osascript >/dev/null <<'APPLESCRIPT'
tell application "Finder"
    tell disk "Rule34 Browser Installer"
        open
        delay 2
        set theWindow to container window
        set current view of theWindow to icon view
        set toolbar visible of theWindow to false
        set statusbar visible of theWindow to false
        set bounds of theWindow to {180, 100, 900, 600}
        set viewOptions to icon view options of theWindow
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 112
        set background picture of viewOptions to file ".background:installer-background.png"
        set position of item "Rule34 Browser.app" of theWindow to {155, 260}
        set position of item "Applications" of theWindow to {565, 260}
        update without registering applications
        close theWindow
    end tell
end tell
APPLESCRIPT
then
    printf 'Warning: Finder window styling could not be applied; the DMG still contains installer artwork and the Applications shortcut.\n' >&2
fi

sync
hdiutil detach "$DEVICE" -quiet
DEVICE=""
hdiutil convert "$RW_DMG" -format UDZO -imagekey zlib-level=9 -o "$DMG"
hdiutil verify "$DMG"

VERIFY_OUTPUT="$(hdiutil attach -readonly -nobrowse -noverify "$DMG")"
DEVICE="$(printf '%s\n' "$VERIFY_OUTPUT" | awk '/^\/dev\// { print $1; exit }')"
MOUNT_POINT="$(printf '%s\n' "$VERIFY_OUTPUT" | awk -F '\t' '/Apple_HFS/ { print $3; exit }')"
if [ -z "$DEVICE" ] ||
   [ -z "$MOUNT_POINT" ] ||
   [ ! -d "$MOUNT_POINT/Rule34 Browser.app" ] ||
   [ ! -L "$MOUNT_POINT/Applications" ] ||
   [ ! -f "$MOUNT_POINT/.background/installer-background.png" ]; then
    printf 'The built disk image failed its contents check.\n' >&2
    exit 1
fi
hdiutil detach "$DEVICE" -quiet
DEVICE=""

printf 'Built and verified %s\n' "$DMG"
