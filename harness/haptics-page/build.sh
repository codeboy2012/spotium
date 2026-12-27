#!/bin/sh
# Builds the Vibrations settings harness for the simulator from the production Vibrations page
# (App/LookPages.m) and Settings/ framework, with the Phase 14 stand-ins for Spotify, audio and the
# haptics hooks. No copy of the page lives in the harness.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
SRC="$ROOT/tweak/Sources"
OUT="$HERE/build"
rm -rf "$OUT"; mkdir -p "$OUT/HapticsPageHarness.app"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)

xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios17.0-simulator" -fobjc-arc -g -O0 \
    -I"$SRC" -isysroot "$SDK" -Wall -Werror -Wno-deprecated-declarations -Wno-unused-function \
    -DSG_VERSION=\"3.6.2\" \
    "$HERE/main.m" "$ROOT/harness/phase14/stubs.m" "$ROOT/harness/phase14/workshop_stubs.m" \
    "$SRC"/Redesigned/NowPlayingBar/SGRMiniArtistOverlay.m "$SRC"/Redesigned/Navbar/SGRTabBarFade.m \
    "$SRC"/Shared/Lyrics/LyricsAwake.m "$SRC"/Shared/Player/HoldSpeed.m \
    "$SRC"/Shared/Player/PlayerVideoChip.m "$SRC"/Shared/Player/GameMode.m \
    "$SRC"/Shared/Privacy/CleanLinks.m \
    "$SRC"/Shared/Lyrics/KaraokeTiming.m "$SRC"/Shared/Lyrics/Protobuf.m \
    "$SRC"/Shared/LyricsSources/LyricsExtraParsers.m \
    "$SRC"/App/LookPages.m "$SRC"/App/About/UpdateChannel.m "$SRC"/App/About/UpdateParser.m \
    "$SRC"/Settings/SGLook.m "$SRC"/Settings/SGModPage.m "$SRC"/Settings/SGPage.m \
    "$SRC"/Settings/SGSearchIndex.m "$SRC"/App/SettingsSearch.m \
    "$SRC"/Settings/SGPageStyle.m "$SRC"/Settings/SGGlowSwitch.m \
    "$SRC"/Core/SGLog.m "$SRC"/Core/SGPrefs.m "$SRC"/Core/SGViewTree.m \
    "$SRC"/Core/SGFlagForce.m "$SRC"/Core/SGUIMode.m \
    "$SRC"/Shared/LookExtras/SGLookPrefs.m "$SRC"/Shared/Localization/SGLocalization.m \
    "$SRC"/Shared/Haptics/HapticsSettings.m \
    "$SRC"/Shared/AIContent/AIContent.m "$SRC"/Shared/AIContent/AIContentCore.m \
    "$SRC"/Shared/Fonts/FontImport.m "$SRC"/Shared/Fonts/FontsCore.m \
    "$SRC"/Shared/ListeningStats/ListeningStatsPage.m "$SRC"/Shared/ListeningStats/SGPlayLog.m \
    "$SRC"/Redesigned/Navbar/TabPicker.m \
    "$SRC"/App/WorkshopPages.m "$SRC"/Shared/Flags/FlagPages.m \
    "$SRC"/Shared/Workshop/SGWorkshopContent.m \
    "$SRC"/Shared/Workshop/SGWorkshopManifest.m \
    "$SRC"/Shared/Workshop/SGWorkshopCatalog.m \
    "$SRC"/Shared/Workshop/SGWorkshopPreset.m \
    "$SRC"/Shared/Workshop/SGWorkshopShaderAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopLyricsAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopTabBarAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopLockScreenAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopPresetAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopAudioPresetAdapter.m \
    "$SRC"/Shared/Shader/SGShaderDefinition.m "$SRC"/Shared/Shader/SGShaderCatalog.m \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreText \
    -framework UniformTypeIdentifiers -framework Foundation -framework AVFoundation -lz \
    -o "$OUT/HapticsPageHarness.app/HapticsPageHarness"

cat > "$OUT/HapticsPageHarness.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>HapticsPageHarness</string>
<key>CFBundleIdentifier</key><string>com.vojta.hapticspageharness</string>
<key>CFBundleName</key><string>HapticsPageHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict>
  <key>UIApplicationSupportsMultipleScenes</key><false/>
</dict>
</dict></plist>
PLIST
echo "built $OUT/HapticsPageHarness.app ($ARCH, iOS 17.0 simulator target)"
