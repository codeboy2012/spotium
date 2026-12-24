#!/usr/bin/env bash
# Builds the "Open in Spotify" Safari web-extension appex from source.
# Usage: scripts/build-safari-extension.sh <host Info.plist> <output directory>
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOST_PLIST="${1:?usage: $0 <host Info.plist> <output directory>}"
OUT="${2:?usage: $0 <host Info.plist> <output directory>}"
NAME=SpotifyGlassLinks
APPEX="$OUT/$NAME.appex"

if ! xcrun --sdk iphoneos --find clang >/dev/null 2>&1; then
  echo "Safari extension requires full Xcode with an iPhoneOS SDK. Select it with xcode-select or DEVELOPER_DIR." >&2
  exit 1
fi

mkdir -p "$OUT"
rm -rf "$APPEX"
mkdir -p "$APPEX"
cp -R "$ROOT/extension/OpenSpotify/Resources/." "$APPEX/"
python3 "$ROOT/scripts/safari-extension-plist.py" "$HOST_PLIST" "$APPEX/Info.plist" "${BUNDLE_ID:-}"

SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
xcrun --sdk iphoneos clang -target arm64-apple-ios16.0 -isysroot "$SDK" \
  -fobjc-arc -fapplication-extension -Os \
  -framework Foundation -framework SafariServices -framework UIKit \
  -Wl,-e,_NSExtensionMain \
  -o "$APPEX/$NAME" "$ROOT/extension/OpenSpotify/SGLinksHandler.m"

codesign --force --sign - "$APPEX" >/dev/null 2>&1
echo "    $APPEX (ad-hoc signed; the IPA signer must re-sign the embedded extension)"
