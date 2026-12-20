#!/bin/sh
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED_DATA="$ROOT/.build/Rule34BrowserIOS-ipa"
OUTPUT_DIR="$ROOT/dist"
OUTPUT="$OUTPUT_DIR/Rule34Browser-iOS-unsigned.ipa"
STAGING="$(mktemp -d "${TMPDIR:-/tmp}/rule34browser-ipa.XXXXXX")"

cleanup() {
    rm -rf "$STAGING"
}
trap cleanup EXIT

xcodebuild \
    -project "$ROOT/Rule34BrowserTV.xcodeproj" \
    -scheme Rule34BrowserIOS \
    -configuration Release \
    -destination "generic/platform=iOS" \
    -derivedDataPath "$DERIVED_DATA" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGN_IDENTITY="" \
    build

APP="$DERIVED_DATA/Build/Products/Release-iphoneos/Rule34BrowserIOS.app"
if [ ! -d "$APP" ]; then
    printf 'The iOS build did not produce %s\n' "$APP" >&2
    exit 1
fi

mkdir -p "$OUTPUT_DIR" "$STAGING/Payload"
ditto "$APP" "$STAGING/Payload/Rule34BrowserIOS.app"
rm -f "$OUTPUT"
(
    cd "$STAGING"
    /usr/bin/zip -qr "$OUTPUT" Payload
)
/usr/bin/unzip -tq "$OUTPUT"

if ! /usr/bin/unzip -Z1 "$OUTPUT" | grep -q '^Payload/Rule34BrowserIOS.app/Info.plist$'; then
    printf 'The IPA is missing the app bundle Info.plist.\n' >&2
    exit 1
fi

printf 'Built unsigned iOS IPA: %s\n' "$OUTPUT"
