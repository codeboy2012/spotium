#!/bin/sh
# Builds the shader harness app for the iOS simulator (host architecture). It compiles the real
# Shared/Shader engine, App/ShaderPages, the Phase 14 look framework and Phase 14 stand-ins.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
SRC="$ROOT/tweak/Sources"
OUT="$HERE/build"
rm -rf "$OUT"; mkdir -p "$OUT/ShaderHarness.app"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)

xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios17.0-simulator" -fobjc-arc -g -O0 \
    -I"$SRC" -isysroot "$SDK" -Wall -Werror -Wno-deprecated-declarations -Wno-unused-function \
    -DSG_VERSION=\"3.6.2\" \
    "$HERE/main.m" "$HERE/shader_stubs.m" "$ROOT/harness/phase14/stubs.m" \
    "$SRC"/App/ShaderPages.m "$SRC"/App/LookPages.m "$SRC"/App/About/UpdateChannel.m \
    "$SRC"/App/About/UpdateParser.m \
    "$SRC"/Shared/Shader/*.m \
    "$SRC"/Settings/SGLook.m "$SRC"/Settings/SGModPage.m "$SRC"/Settings/SGPage.m \
    "$SRC"/Settings/SGPageStyle.m "$SRC"/Settings/SGGlowSwitch.m \
    "$SRC"/Core/SGLog.m "$SRC"/Core/SGPrefs.m "$SRC"/Core/SGViewTree.m \
    "$SRC"/Core/SGFlagForce.m "$SRC"/Core/SGUIMode.m \
    "$SRC"/Shared/LookExtras/SGLookPrefs.m "$SRC"/Shared/Localization/SGLocalization.m \
    "$SRC"/Shared/Haptics/HapticsSettings.m \
    "$SRC"/Shared/AIContent/AIContent.m "$SRC"/Shared/AIContent/AIContentCore.m \
    "$SRC"/Shared/Fonts/FontImport.m "$SRC"/Shared/Fonts/FontsCore.m \
    "$SRC"/Shared/ListeningStats/ListeningStatsPage.m "$SRC"/Shared/ListeningStats/SGPlayLog.m \
    "$SRC"/Redesigned/Navbar/TabPicker.m \
    -framework UIKit -framework QuartzCore -framework Metal -framework MetalKit \
    -framework CoreGraphics -framework CoreText -framework UniformTypeIdentifiers \
    -framework Foundation -lz \
    -o "$OUT/ShaderHarness.app/ShaderHarness"

cat > "$OUT/ShaderHarness.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>ShaderHarness</string>
<key>CFBundleIdentifier</key><string>com.vojta.shaderharness</string>
<key>CFBundleName</key><string>ShaderHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
<key>UISupportedInterfaceOrientations</key><array><string>UIInterfaceOrientationPortrait</string></array>
<key>UIApplicationSceneManifest</key><dict>
  <key>UIApplicationSupportsMultipleScenes</key><false/>
</dict>
</dict></plist>
PLIST
echo "built $OUT/ShaderHarness.app ($ARCH, iOS 17.0 simulator target)"
