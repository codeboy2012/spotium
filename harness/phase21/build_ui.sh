#!/bin/sh
# Builds the Phase 21 UI harness app for the iOS simulator. The real SGLook/SGModPage/SGPageStyle/
# Licenses/SGLicenseCatalog/SGLicenseTexts/SGLocalization sources are compiled; harness/phase14/stubs.m
# stands in only for Spotify and unrelated pages.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
SRC="$ROOT/tweak/Sources"
OUT="$HERE/build/Phase21UIHarness.app"
rm -rf "$OUT"; mkdir -p "$OUT"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)

xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios17.0-simulator" -fobjc-arc -g -O0 \
    -I"$SRC" -isysroot "$SDK" -Wall -Wno-deprecated-declarations -Wno-unused-function -Wno-unused-variable \
    -DSG_VERSION=\"4.0.0\" \
    "$HERE/ui_main.m" "$ROOT/harness/phase14/stubs.m" \
    "$SRC/App/About/Licenses.m" \
    "$SRC/Settings/SGLook.m" "$SRC/Settings/SGModPage.m" "$SRC/Settings/SGPage.m" \
    "$SRC/Settings/SGPageStyle.m" "$SRC/Settings/SGGlowSwitch.m" \
    "$SRC/Core/SGLog.m" "$SRC/Core/SGPrefs.m" "$SRC/Core/SGViewTree.m" \
    "$SRC/Core/SGFlagForce.m" "$SRC/Core/SGUIMode.m" \
    "$SRC/Shared/LookExtras/SGLookPrefs.m" \
    "$SRC/Shared/Gestures/GestureZones.m" \
    "$SRC/Shared/Haptics/HapticsSettings.m" \
    "$SRC/Shared/ListeningStats/SGPlayLog.m" \
    "$SRC/Shared/Localization/SGLocalization.m" \
    "$SRC/Shared/Legal/SGLicenseCatalog.m" "$SRC/Shared/Legal/SGLicenseTexts.m" \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreText \
    -framework Foundation -lz \
    -o "$OUT/Phase21UIHarness"

cat > "$OUT/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Phase21UIHarness</string>
<key>CFBundleIdentifier</key><string>com.vojta.phase21uiharness</string>
<key>CFBundleName</key><string>Phase21UIHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict>
  <key>UIApplicationSupportsMultipleScenes</key><false/>
</dict>
</dict></plist>
PLIST
echo "built $OUT ($ARCH, iOS 17.0 simulator target)"
